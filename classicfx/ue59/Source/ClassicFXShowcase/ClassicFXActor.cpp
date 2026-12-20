#include "ClassicFXActor.h"

#include "Components/SceneComponent.h"
#include "HAL/FileManager.h"
#include "Materials/MaterialInterface.h"
#include "Misc/Compression.h"
#include "ProceduralMeshComponent.h"
#include "Serialization/Archive.h"

DEFINE_LOG_CATEGORY_STATIC(LogClassicFXClip, Log, All);

namespace
{
    static_assert(PLATFORM_LITTLE_ENDIAN && sizeof(FClassicFXVertex) == 52);
    static_assert(STRUCT_OFFSET(FClassicFXVertex, Kind) == 32);

    // Bound the allocations made from file-supplied counts before reading any vertex data.
    constexpr int32 MaxVerticesPerFrame = 1 << 20;
    constexpr int32 MaxFrames = 1 << 20;

    bool ValidVertex(const FClassicFXVertex& V)
    {
        return V.Kind <= 10 && !V.Position.ContainsNaN() && !V.UV.ContainsNaN()
            && !V.Emission.ContainsNaN() && FMath::IsFinite(V.Params[0])
            && FMath::IsFinite(V.Params[1]) && FMath::IsFinite(V.Params[2]) && FMath::IsFinite(V.Params[3]);
    }
}

bool UClassicFXClip::ImportClip(const FString& Filename)
{
    const auto Fail = [&Filename](const TCHAR* Reason, int32 Index = INDEX_NONE)
    {
        UE_LOG(LogClassicFXClip, Error, TEXT("%s (frame %d) in %s"), Reason, Index, *Filename);
        return false;
    };

    TUniquePtr<FArchive> Reader(IFileManager::Get().CreateFileReader(*Filename));
    if (!Reader || Reader->TotalSize() < 12)
    {
        return Fail(TEXT("Missing CFX1 header"));
    }
    char Magic[4];
    int32 FrameCount = 0;
    float Duration = 0.f;
    Reader->Serialize(Magic, 4);
    *Reader << FrameCount << Duration;
    if (Reader->IsError() || FMemory::Memcmp(Magic, "CFX1", 4) != 0
        || FrameCount <= 0 || FrameCount > MaxFrames || FrameCount * 4 > Reader->TotalSize() - 12
        || !FMath::IsFinite(Duration) || Duration <= UE_SMALL_NUMBER)
    {
        return Fail(TEXT("Invalid CFX1 header"));
    }

    // Read one frame at a time. Only replace an existing asset after validating the entire clip.
    TArray<FClassicFXVertex> Vertices;
    TArray<int32> Offsets;
    TArray<int32> Counts;
    TArray<uint8> Data;
    Offsets.Reserve(FrameCount + 1);
    Counts.Reserve(FrameCount);
    Offsets.Add(0);
    for (int32 Index = 0; Index < FrameCount; ++Index)
    {
        if (Reader->TotalSize() - Reader->Tell() < 4)
        {
            return Fail(TEXT("Missing vertex count"), Index);
        }
        int32 Count = 0;
        *Reader << Count;
        const int64 Size = int64(Count) * int64(sizeof(FClassicFXVertex));
        if (Reader->IsError() || Count < 0 || Count > MaxVerticesPerFrame
            || Count % 3 != 0 || Size > Reader->TotalSize() - Reader->Tell())
        {
            return Fail(TEXT("Invalid triangle count or truncated frame"), Index);
        }
        if (Count > 0)
        {
            Vertices.SetNumUninitialized(Count, EAllowShrinking::No);
            Reader->Serialize(Vertices.GetData(), Size);
            if (Reader->IsError() || Vertices.ContainsByPredicate([](const FClassicFXVertex& V) { return !ValidVertex(V); }))
            {
                return Fail(TEXT("Invalid vertex data"), Index);
            }
            int64 SizeZ = 0;
            if (!FCompression::CompressMemoryBound(NAME_Zlib, SizeZ, Size) || SizeZ > MAX_int32 - Data.Num())
            {
                return Fail(TEXT("Clip exceeds asset size limit"), Index);
            }
            const int32 Start = Data.AddUninitialized(int32(SizeZ));
            if (!FCompression::CompressMemory(NAME_Zlib, Data.GetData() + Start, SizeZ, Vertices.GetData(), Size))
            {
                return Fail(TEXT("Could not compress frame"), Index);
            }
            Data.SetNum(Start + int32(SizeZ), EAllowShrinking::No);
        }
        Counts.Add(Count);
        Offsets.Add(Data.Num());
    }
    if (Reader->Tell() != Reader->TotalSize() || !Reader->Close())
    {
        return Fail(TEXT("Unexpected end of CFX1 stream"));
    }

    Modify();
    DurationSeconds = Duration;
    FrameOffsets = MoveTemp(Offsets);
    VertexCounts = MoveTemp(Counts);
    CompressedFrames = MoveTemp(Data);
    MarkPackageDirty();
    return true;
}

bool UClassicFXClip::ReadFrame(int32 Index, TArray<FClassicFXVertex>& OutVertices) const
{
    if (!VertexCounts.IsValidIndex(Index) || !FrameOffsets.IsValidIndex(Index + 1))
    {
        return false;
    }
    const int32 Count = VertexCounts[Index];
    const int32 Begin = FrameOffsets[Index];
    const int32 End = FrameOffsets[Index + 1];
    if (Count < 0 || Count > MaxVerticesPerFrame || Count % 3 != 0
        || Begin < 0 || End < Begin || End > CompressedFrames.Num() || (Count == 0) != (Begin == End))
    {
        return false;
    }
    OutVertices.SetNumUninitialized(Count, EAllowShrinking::No);
    return Count == 0 || FCompression::UncompressMemory(NAME_Zlib, OutVertices.GetData(),
        int64(Count) * sizeof(FClassicFXVertex), CompressedFrames.GetData() + Begin, End - Begin);
}

AClassicFXActor::AClassicFXActor()
{
    PrimaryActorTick.bCanEverTick = true;
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
}

void AClassicFXActor::PostRegisterAllComponents()
{
    Super::PostRegisterAllComponents();
    // A placed actor loaded from a level can skip OnConstruction.
    if (!Surface && !IsTemplate())
    {
        Sample(PlaybackTime);
    }
}

void AClassicFXActor::OnConstruction(const FTransform& Transform)
{
    Super::OnConstruction(Transform);
    DisplayedFrame = INDEX_NONE;
    Sample(0.);
}

void AClassicFXActor::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (bAutoPlay)
    {
        Sample(PlaybackTime + double(DeltaSeconds) * PlayRate);
    }
}

void AClassicFXActor::SetTimeSeconds(float Seconds)
{
    Sample(Seconds);
}

void AClassicFXActor::Sample(double Seconds)
{
    if (!Clip || !EffectMaterial || Clip->GetFrameCount() == 0 || !FMath::IsFinite(Seconds)
        || !FMath::IsFinite(Clip->DurationSeconds) || Clip->DurationSeconds <= UE_SMALL_NUMBER)
    {
        if (Surface && Surface->GetNumSections() > 0)
        {
            Surface->ClearAllMeshSections();
        }
        DisplayedFrame = INDEX_NONE;
        return;
    }
    if (!Surface)
    {
        Surface = NewObject<UProceduralMeshComponent>(this, NAME_None, RF_Transient);
        Surface->SetupAttachment(GetRootComponent());
        Surface->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Surface->SetGenerateOverlapEvents(false);
        Surface->SetCanEverAffectNavigation(false);
        Surface->SetCastShadow(false);
        Surface->RegisterComponent();
    }
    Surface->SetMaterial(0, EffectMaterial);

    const double Duration = Clip->DurationSeconds;
    PlaybackTime = FMath::Fmod(Seconds, Duration);
    if (PlaybackTime < 0.)
    {
        PlaybackTime += Duration;
    }
    // Rounding avoids sampling the previous frame at times such as float(17 / 60).
    const int32 Count = Clip->GetFrameCount();
    const int32 Index = FMath::RoundToInt32(PlaybackTime * Count / Duration) % Count;
    if (DisplayedFrame == Index && DisplayedClip.Get() == Clip.Get())
    {
        return;
    }
    if (!Clip->ReadFrame(Index, Frame))
    {
        UE_LOG(LogClassicFXClip, Error, TEXT("Cannot decode frame %d of %s"), Index, *Clip->GetPathName());
        Frame.Reset();
    }
    DisplayedFrame = Index;
    DisplayedClip = Clip.Get();
    UpdateGeometry();
}

void AClassicFXActor::UpdateGeometry()
{
    const int32 Count = Frame.Num();
    if (Count == 0)
    {
        if (Surface->GetNumSections() > 0)
        {
            Surface->ClearAllMeshSections();
        }
        return;
    }

    Positions.SetNumUninitialized(Count, EAllowShrinking::No);
    Colors.SetNumUninitialized(Count, EAllowShrinking::No);
    for (TArray<FVector2D>& Channel : UVs)
    {
        Channel.SetNumUninitialized(Count, EAllowShrinking::No);
    }
    for (int32 I = 0; I < Count; ++I)
    {
        const FClassicFXVertex& V = Frame[I];
        Positions[I] = FVector(-V.Position.Z, V.Position.X, V.Position.Y) * 100.;
        UVs[0][I] = FVector2D(V.UV);
        UVs[1][I] = FVector2D(V.Emission.X, V.Emission.Y);
        UVs[2][I] = FVector2D(V.Emission.Z, V.Params[0]);
        UVs[3][I] = FVector2D(V.Params[1], V.Params[2]);

        // Preserve the shader's kind byte and 6.10 fixed-point flipbook index without sRGB conversion.
        const int32 Packed = FMath::RoundToInt32(FMath::Clamp(V.Params[3], 0.f, 63.999f) * 1024.f);
        Colors[I] = FColor(uint8(V.Kind), uint8(Packed >> 8), uint8(Packed & 255), 255);
    }

    const FProcMeshSection* Section = Surface->GetProcMeshSection(0);
    if (Section && Section->ProcVertexBuffer.Num() == Count)
    {
        Surface->UpdateMeshSection(0, Positions, {}, UVs[0], UVs[1], UVs[2], UVs[3], Colors, {});
    }
    else
    {
        // The source is an ordered triangle list. Keep the same order for translucent layers.
        Indices.SetNumUninitialized(Count, EAllowShrinking::No);
        for (int32 I = 0; I < Count; ++I)
        {
            Indices[I] = I;
        }
        Surface->CreateMeshSection(0, Positions, Indices, {}, UVs[0], UVs[1], UVs[2], UVs[3], Colors, {}, false);
    }
}
