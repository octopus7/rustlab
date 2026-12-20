#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "ShowcaseGameMode.generated.h"

/** The director controls the view. Leave the origin free for the effects. */
UCLASS()
class CLASSICFXSHOWCASE_API AShowcaseGameMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    AShowcaseGameMode()
    {
        DefaultPawnClass = nullptr;
        HUDClass = nullptr;
    }
};
