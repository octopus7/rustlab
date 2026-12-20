#pragma once

#include "CoreMinimal.h"
#include "Engine/DataAsset.h"
#include "GameFramework/Actor.h"
#include "ClassicFXActor.generated.h"

class UMaterialInterface;
class UProceduralMeshComponent;

// CFX1 stores unindexed triangles using the Rust mesh::Vertex layout.
struct FClassicFXVertex
{
    FVector3f Position;
    FVector2f UV;
    FVector3f Emission;
    uint32 Kind;
    float Params[4];
};

/** One independently seekable, baked 3D effect. */
UCLASS(BlueprintType)
class CLASSICFXSHOWCASE_API UClassicFXClip : public UDataAsset
{
    GENERATED_BODY()

public:
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "ClassicFX")
    float DurationSeconds = 0.f;

    UFUNCTION(BlueprintPure, Category = "ClassicFX")
    int32 GetFrameCount() const { return VertexCounts.Num(); }

    UFUNCTION(BlueprintCallable, Category = "ClassicFX")
    bool ImportClip(const FString& Filename);

    bool ReadFrame(int32 Index, TArray<FClassicFXVertex>& OutVertices) const;

private:
    // Adjacent offsets delimit a single zlib stream. An empty frame takes no space.
    UPROPERTY()
    TArray<int32> FrameOffsets;

    UPROPERTY()
    TArray<int32> VertexCounts;

    UPROPERTY()
    TArray<uint8> CompressedFrames;
};

/** Plays a clip in local space. Disable Auto Play to drive it with an external clock. */
UCLASS(Blueprintable)
class CLASSICFXSHOWCASE_API AClassicFXActor : public AActor
{
    GENERATED_BODY()

public:
    AClassicFXActor();

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "ClassicFX")
    TObjectPtr<UClassicFXClip> Clip;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "ClassicFX")
    TObjectPtr<UMaterialInterface> EffectMaterial;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "ClassicFX")
    bool bAutoPlay = true;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "ClassicFX")
    float PlayRate = 1.f;

    /** Sample absolute clip time in seconds, including negative times and loop boundaries. */
    UFUNCTION(BlueprintCallable, Category = "ClassicFX")
    void SetTimeSeconds(float Seconds);

    virtual void OnConstruction(const FTransform& Transform) override;
    virtual void PostRegisterAllComponents() override;
    virtual void Tick(float DeltaSeconds) override;

private:
    void Sample(double Seconds);
    void UpdateGeometry();

    // Only the root transform and asset references are stored in the level.
    UPROPERTY(Transient, DuplicateTransient)
    TObjectPtr<UProceduralMeshComponent> Surface;

    TWeakObjectPtr<UClassicFXClip> DisplayedClip;
    int32 DisplayedFrame = INDEX_NONE;
    double PlaybackTime = 0.;

    TArray<FClassicFXVertex> Frame;
    TArray<FVector> Positions;
    TArray<int32> Indices;
    TArray<FVector2D> UVs[4];
    TArray<FColor> Colors;
};
