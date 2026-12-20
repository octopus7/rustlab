#pragma once

#include "CoreMinimal.h"
#include "Kismet/BlueprintFunctionLibrary.h"
#include "GeneralFXBuilder.generated.h"

// Editor-only. The generated assets use Niagara and built-in engine classes.
UCLASS()
class GENERALFXBUILDER_API UGeneralFXBuilder : public UBlueprintFunctionLibrary
{
    GENERATED_BODY()
public:
    UFUNCTION(BlueprintCallable, Category="General VFX")
    static FString BuildSystem(const FString& Id, int32 Count, int32 Meshes, bool Sprites,
        const TArray<int32>& MeshTags, FVector BoundsMin, FVector BoundsMax, const TArray<FString>& Layers);

    UFUNCTION(BlueprintCallable, Category="General VFX")
    static bool VerifySystem(const FString& Id);
};
