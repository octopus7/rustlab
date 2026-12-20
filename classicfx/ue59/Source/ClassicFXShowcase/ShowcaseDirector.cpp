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
    bCutToBird = ViewName.Equals(TEXT("Cut"), ESearchCase::IgnoreCase);
    UE_LOG(LogShowcase, Display, TEXT("Camera path: %s"), bCutToBird ? TEXT("Eye to Bird") : bBirdView ? TEXT("Bird") : TEXT("Eye"));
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
    FParse::Value(Args, TEXT("ResX="), CaptureWidth);
    FParse::Value(Args, TEXT("ResY="), CaptureHeight);
    if (CaptureFps <= 0 || CaptureFps > 240 || FrameCount <= 0 || StartFrame < 0 ||
        CaptureWidth <= 0 || CaptureWidth > 3840 || CaptureHeight <= 0 || CaptureHeight > 2160 ||
        CaptureWidth * 9 != CaptureHeight * 16 ||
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
    const double T = ShotProgress * ShotProgress * (3.0 - 2.0 * ShotProgress);
    const double Arc = 4.0 * T * (1.0 - T);
    const double Fov = bBirdView ? 45.0 : 49.0;
    if (bBirdView)
    {
        // Each target is the visual centre of a row in showcase.py, before room scaling.
        // Descend with the tighter spacing of the front stations, keeping three across.
        const double A = FMath::SmoothStep(0.035, 0.565, ShotProgress);
        const double B = FMath::SmoothStep(0.525, 0.975, ShotProgress);
        const FVector Rear(1050.0, 42.0, 145.0);
        const FVector Middle(-110.0, -8.0, 110.0);
        const FVector Front(-655.0, 4.0, 51.0);
        const FVector Target = Rear + (Middle - Rear) * A + (Front - Middle) * B;
        const double Span = 2330.0 - 745.0 * A - 580.0 * B;
        // Steepen the final view so the middle rune clears the top of the frame.
        const FRotator Look(-57.0 + 2.0 * T - 9.5 * B, 0.0, 0.0);
        const double Distance = 0.5 * Span / FMath::Tan(FMath::DegreesToRadians(0.5 * Fov));
        SetActorLocationAndRotation((Target - Look.Vector() * Distance) * RoomScale, Look);
    }
    else
    {
        const double Yaw = 7.0 - 12.0 * T;
        const double Arm = 1770.0 + 60.0 * T - 110.0 * Arc;
        const double Angle = FMath::DegreesToRadians(Yaw);
        const FVector Eye(-Arm * FMath::Cos(Angle), -Arm * FMath::Sin(Angle), 512.0 - 8.0 * T - 20.0 * Arc);
        SetActorLocationAndRotation(Eye * RoomScale, FRotator(-13.5 - 0.3 * Arc, Yaw, 0.0));
    }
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
    // Put the second slash at the middle row and the ground wave at the end of the descent.
    if (bBirdView)
    {
        Seconds = FMath::Fmod(Seconds + 0.30, LoopDurationSeconds);
    }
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
    double Progress = static_cast<double>(ShotFrame) / (2 * FramesPerLoop - 1);
    if (bCutToBird)
    {
        bBirdView = ShotFrame >= FramesPerLoop;
        if (bBirdView)
        {
            Progress = static_cast<double>(ShotFrame - FramesPerLoop) / (FramesPerLoop - 1);
        }
        if (ShotFrame == FramesPerLoop && Warmup == 0)
        {
            UE_LOG(LogShowcase, Display, TEXT("Cut to descending bird view at frame %lld"), ShotFrame);
        }
    }
    Sample(LoopTime, Progress);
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
    if (Width != CaptureWidth || Height != CaptureHeight || Pixels.Num() != Width * Height ||
        IFileManager::Get().FileExists(*Filename) ||
        !FImageUtils::SaveImageByExtension(*Filename, FImageView(Pixels.GetData(), Width, Height)))
    {
        UE_LOG(LogShowcase, Error, TEXT("Could not save %dx%d to %s. Expected %dx%d and an empty folder."),
            Width, Height, *Filename, CaptureWidth, CaptureHeight);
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
