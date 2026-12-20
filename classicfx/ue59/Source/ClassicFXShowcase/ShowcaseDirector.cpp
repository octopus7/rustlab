#include "ShowcaseDirector.h"

#include "ClassicFXActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/GameViewportClient.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "HAL/FileManager.h"
#include "ImageUtils.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "UnrealClient.h"

#if WITH_EDITOR
#include "AgentAsyncBarrier.h"
#endif

DEFINE_LOG_CATEGORY_STATIC(LogShowcase, Log, All);

namespace
{
    constexpr double LoopDurationSeconds = 2.5;
    constexpr double ShotDurationSeconds = 2.0 * LoopDurationSeconds;
    constexpr double RoomScale = 0.38; // Matches Tools/showcase.py.
}

AShowcaseDirector::AShowcaseDirector(const FObjectInitializer& ObjectInitializer)
    : Super(ObjectInitializer)
{
    PrimaryActorTick.bCanEverTick = true;
    UCameraComponent* Camera = GetCameraComponent();
    Camera->SetFieldOfView(49.0f);
    Camera->SetAspectRatio(16.0f / 9.0f);
    Camera->SetConstraintAspectRatio(true);
    FPostProcessSettings& Post = Camera->PostProcessSettings;
    // Keep the embers and thin arcs visible without pumping exposure on every hit.
    Post.bOverride_AutoExposureMethod = true;
    Post.AutoExposureMethod = AEM_Manual;
    Post.bOverride_AutoExposureApplyPhysicalCameraExposure = true;
    Post.AutoExposureApplyPhysicalCameraExposure = false;
    Post.bOverride_AutoExposureBias = true;
    Post.AutoExposureBias = 0.0f;
    Post.bOverride_BloomIntensity = true;
    Post.BloomIntensity = 0.68f;
    Post.bOverride_MotionBlurAmount = true;
    Post.MotionBlurAmount = 0.0f;
    Post.bOverride_VignetteIntensity = true;
    Post.VignetteIntensity = 0.0f;
    Post.bOverride_LensFlareIntensity = true;
    Post.LensFlareIntensity = 0.0f;
}

void AShowcaseDirector::BeginPlay()
{
    Super::BeginPlay();
    const TCHAR* Args = FCommandLine::Get();
    FString ViewName;
    FParse::Value(Args, TEXT("ClassicFXView="), ViewName);
    bBirdView = ViewName.Equals(TEXT("Bird"), ESearchCase::IgnoreCase);
    UE_LOG(LogShowcase, Display, TEXT("Camera path: %s"), bBirdView ? TEXT("Bird") : TEXT("Eye"));
    if (DistortionMaterial && !FParse::Param(Args, TEXT("ClassicFXNoDistortion")))
    {
        DistortionInstance = UMaterialInstanceDynamic::Create(DistortionMaterial.Get(), this);
        GetCameraComponent()->AddOrUpdateBlendable(DistortionInstance.Get());
        UE_LOG(LogShowcase, Display, TEXT("Camera distortion enabled using %s"), *DistortionMaterial->GetName());
    }
    if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
    {
        Player->bAutoManageActiveCameraTarget = false;
        Player->SetViewTarget(this);
    }
    for (TActorIterator<AClassicFXActor> It(GetWorld()); It; ++It)
    {
        if (!It->bAutoPlay && It->Clip && It->EffectMaterial && It->Clip->GetFrameCount() > 0)
        {
            Effects.Add(*It);
        }
    }
    Sample(0.0, 0.0);

    if (!FParse::Value(Args, TEXT("ClassicFXCapture="), CaptureDirectory) || CaptureDirectory.IsEmpty())
    {
        return;
    }
    CaptureDirectory = FPaths::ConvertRelativePathToFull(CaptureDirectory);
    FParse::Value(Args, TEXT("ClassicFXFps="), CaptureFps);
    FParse::Value(Args, TEXT("ClassicFXFrames="), FrameCount);
    FParse::Value(Args, TEXT("ClassicFXStartFrame="), StartFrame);
    if (CaptureFps <= 0 || CaptureFps > 240 || FrameCount <= 0 || StartFrame < 0 ||
        Effects.Num() != 9 || !IFileManager::Get().MakeDirectory(*CaptureDirectory, true))
    {
        UE_LOG(LogShowcase, Error, TEXT("Check capture arguments, directory and effect count (%d)."), Effects.Num());
        FinishCapture(false);
        return;
    }
    ScreenshotHandle = UGameViewportClient::OnScreenshotCaptured().AddUObject(
        this, &AShowcaseDirector::CaptureFrame);
    UE_LOG(LogShowcase, Display, TEXT("Recording nine effects to %s at %d fps (%d frames)."),
        *CaptureDirectory, CaptureFps, FrameCount);
}

void AShowcaseDirector::MoveCamera(double ShotProgress)
{
    // Ease the truck through its endpoints and arc in slightly at mid-shot.
    const double T = ShotProgress * ShotProgress * (3.0 - 2.0 * ShotProgress);
    const double Arc = 4.0 * T * (1.0 - T);
    const double Yaw = bBirdView ? -14.0 + 34.0 * T : 7.0 - 12.0 * T;
    const double Pitch = bBirdView ? -58.8 + 0.6 * T : -13.5 - 0.3 * Arc;
    const double Arm = bBirdView ? 1460.0 + 110.0 * T : 1770.0 + 60.0 * T - 110.0 * Arc;
    const double Height = bBirdView ? 2490.0 + 80.0 * T : 512.0 - 8.0 * T - 20.0 * Arc;
    const double Fov = bBirdView ? 69.5 - 1.7 * Arc : 49.0;
    const double Angle = FMath::DegreesToRadians(Yaw);
    const FVector Pivot = FVector(bBirdView ? 205.0 : 0.0, 0.0, 0.0);
    const FVector Offset(-Arm * FMath::Cos(Angle), -Arm * FMath::Sin(Angle), Height);
    SetActorLocationAndRotation((Pivot + Offset) * RoomScale, FRotator(Pitch, Yaw, 0.0));
    GetCameraComponent()->SetFieldOfView(static_cast<float>(Fov));

    if (DistortionInstance)
    {
        // The post-process pass projects its world-space anchors with this same lens.
        DistortionInstance->SetVectorParameterValue(TEXT("CamPosition"), GetActorLocation());
        DistortionInstance->SetVectorParameterValue(TEXT("CamForward"), GetActorForwardVector());
        DistortionInstance->SetVectorParameterValue(TEXT("CamRight"), GetActorRightVector());
        DistortionInstance->SetVectorParameterValue(TEXT("CamUp"), GetActorUpVector());
        const double Focal = 640.0 / FMath::Tan(FMath::DegreesToRadians(0.5 * Fov));
        DistortionInstance->SetScalarParameterValue(TEXT("CamFocal"), static_cast<float>(Focal));
    }
}

void AShowcaseDirector::Sample(double Seconds, double ShotProgress)
{
    MoveCamera(ShotProgress);
    if (DistortionInstance)
    {
        DistortionInstance->SetScalarParameterValue(TEXT("LoopSeconds"), static_cast<float>(Seconds));
    }
    for (const TWeakObjectPtr<AClassicFXActor>& WeakEffect : Effects)
    {
        if (AClassicFXActor* Effect = WeakEffect.Get())
        {
            Effect->SetTimeSeconds(static_cast<float>(Seconds * Effect->PlayRate));
        }
    }
}

void AShowcaseDirector::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (CaptureDirectory.IsEmpty())
    {
        // Reverse the rail after five seconds in Play mode so the camera never jumps.
        const double Progress = 1.0 - FMath::Abs(PlaybackSeconds / ShotDurationSeconds - 1.0);
        Sample(FMath::Fmod(PlaybackSeconds, LoopDurationSeconds), Progress);
        PlaybackSeconds = FMath::Fmod(PlaybackSeconds + DeltaSeconds, 2.0 * ShotDurationSeconds);
        return;
    }
    if (bPending)
    {
        if (!FScreenshotRequest::IsScreenshotRequested())
        {
            UE_LOG(LogShowcase, Error, TEXT("Missing viewport readback. Use SDR and r.ScreenshotDelegate=1."));
            FinishCapture(false);
        }
        return;
    }

    // Only advance after the actual player viewport returned the previous frame.
    const int32 FramesPerLoop = FMath::RoundToInt32(LoopDurationSeconds * CaptureFps);
    const int64 ShotFrame = (static_cast<int64>(StartFrame) + Frame) % (2 * FramesPerLoop);
    const double LoopTime = static_cast<double>(ShotFrame % FramesPerLoop) / CaptureFps;
    Sample(LoopTime, static_cast<double>(ShotFrame) / (2 * FramesPerLoop - 1));
    if (Warmup > 0)
    {
#if WITH_EDITOR
        if (Warmup == 8 && !UE::AgentMode::WaitForAsyncWork().bComplete)
        {
            UE_LOG(LogShowcase, Error, TEXT("Shaders or streaming assets did not finish before capture."));
            FinishCapture(false);
            return;
        }
#endif
        --Warmup;
        return;
    }
    APlayerController* Player = GetWorld()->GetFirstPlayerController();
    if (!Player || Player->GetViewTarget() != this)
    {
        UE_LOG(LogShowcase, Error, TEXT("The showcase camera is not the active player view."));
        FinishCapture(false);
        return;
    }
    bPending = true;
    FScreenshotRequest::RequestScreenshot(false);
}

void AShowcaseDirector::CaptureFrame(int32 Width, int32 Height, const TArray<FColor>& Pixels)
{
    if (!bPending)
    {
        return;
    }
    bPending = false;
    const FString Filename = CaptureDirectory / FString::Printf(TEXT("%04d.png"), Frame + 1);
    if (Width != 1280 || Height != 720 || Pixels.Num() != Width * Height ||
        IFileManager::Get().FileExists(*Filename) ||
        !FImageUtils::SaveImageByExtension(*Filename, FImageView(Pixels.GetData(), Width, Height)))
    {
        UE_LOG(LogShowcase, Error, TEXT("Could not save %dx%d to %s. Use 1280x720 and an empty folder."),
            Width, Height, *Filename);
        FinishCapture(false);
        return;
    }
    ++Frame;
    if (Frame % CaptureFps == 0 || Frame == FrameCount)
    {
        UE_LOG(LogShowcase, Display, TEXT("Captured %d / %d"), Frame, FrameCount);
    }
    if (Frame == FrameCount)
    {
        FinishCapture(true);
    }
}

void AShowcaseDirector::FinishCapture(bool bSuccess)
{
    SetActorTickEnabled(false);
    FPlatformMisc::RequestExitWithStatus(false, bSuccess ? 0 : 1, TEXT("ClassicFX capture finished"));
}

void AShowcaseDirector::EndPlay(const EEndPlayReason::Type EndPlayReason)
{
    UGameViewportClient::OnScreenshotCaptured().Remove(ScreenshotHandle);
    Super::EndPlay(EndPlayReason);
}
