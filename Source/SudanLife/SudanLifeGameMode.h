#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "SudanLifeGameMode.generated.h"

UCLASS()
class SUDANLIFE_API ASudanLifeGameMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    ASudanLifeGameMode();

protected:
    virtual void BeginPlay() override;
};
