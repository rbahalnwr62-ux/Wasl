#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "SudanLifeHUD.generated.h"

UCLASS()
class SUDANLIFE_API ASudanLifeHUD : public AHUD
{
    GENERATED_BODY()

public:
    void SetObjective(const FString& InObjective, const FString& InHint);

protected:
    virtual void DrawHUD() override;

private:
    FString Objective = TEXT("استلم الطرد من سوق أم درمان | Pick up parcel at Omdurman Market");
    FString Hint = TEXT("يسار: حركة | يمين: تفاعل / مركبة | Left: move | Right: interact / vehicle");
};
