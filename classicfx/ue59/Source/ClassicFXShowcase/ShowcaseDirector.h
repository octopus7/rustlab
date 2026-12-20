#pragma once

#include "CoreMinimal.h"
#include "Camera/CameraActor.h"
#include "ShowcaseDirector.generated.h"

class AClassicFXActor;
class UMaterialInstanceDynamic;
class UMaterialInterface;

/** Shared playback clock and player camera for the practice room. */
UCLASS()
class CLASSICFXSHOWCASE_API AShowcaseDirector : public ACameraActor
{
    GENERATED_BODY()

public:
    AShowcaseDirector(const FObjectInitializer& ObjectInitializer);
    virtual void Tick(float DeltaSeconds) override;

    /** Optional localized distortion applied to the player camera. */
    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "ClassicFX")
    TObjectPtr<UMaterialInterface> DistortionMaterial;

protected:
    virtual void BeginPlay() override;
    virtual void EndPlay(const EEndPlayReason::Type EndPlayReason) override;

private:
    void Sample(double Seconds, double ShotProgress);
    void MoveCamera(double ShotProgress);
    void CaptureFrame(int32 Width, int32 Height, const TArray<FColor>& Pixels);
    void FinishCapture(bool bSuccess);

    UPROPERTY(Transient)
    TObjectPtr<UMaterialInstanceDynamic> DistortionInstance;

    TArray<TWeakObjectPtr<AClassicFXActor>> Effects;
    double PlaybackSeconds = 0.0;
    FString CaptureDirectory;
    FDelegateHandle ScreenshotHandle;
    int32 CaptureFps = 60;
    int32 FrameCount = 300;
    int32 StartFrame = 0;
    int32 CaptureWidth = 1280;
    int32 CaptureHeight = 720;
    int32 Frame = 0;
    int32 Warmup = 12;
    bool bPending = false;
    bool bBirdView = false;
    bool bCutToBird = false;
};
