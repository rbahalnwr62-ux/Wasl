#include "SudanLifeHUD.h"

#include "Engine/Canvas.h"
#include "Engine/Engine.h"

void ASudanLifeHUD::SetObjective(const FString& InObjective, const FString& InHint)
{
    Objective = InObjective;
    Hint = InHint;
}

void ASudanLifeHUD::DrawHUD()
{
    Super::DrawHUD();

    if (!Canvas)
    {
        return;
    }

    const float Scale = FMath::Clamp(Canvas->ClipX / 1080.0f, 0.75f, 1.5f);
    const float Padding = 18.0f * Scale;
    const float PanelHeight = 90.0f * Scale;
    DrawRect(FLinearColor(0.055f, 0.075f, 0.068f, 0.88f),
        Padding, Padding, Canvas->ClipX - Padding * 2.0f, PanelHeight);
    DrawText(Objective, FLinearColor::White, Padding * 1.7f, Padding * 1.4f,
        GEngine->GetMediumFont(), Scale, false);
    DrawText(Hint, FLinearColor(0.94f, 0.84f, 0.66f, 1.0f),
        Padding * 1.7f, Padding * 1.4f + 32.0f * Scale,
        GEngine->GetSmallFont(), Scale, false);

    DrawRect(FLinearColor(0.055f, 0.075f, 0.068f, 0.62f),
        Canvas->ClipX * 0.04f, Canvas->ClipY * 0.78f,
        Canvas->ClipX * 0.20f, Canvas->ClipY * 0.14f);
    DrawText(TEXT("MOVE / حركة"), FLinearColor::White,
        Canvas->ClipX * 0.06f, Canvas->ClipY * 0.81f,
        GEngine->GetSmallFont(), Scale, false);
    DrawRect(FLinearColor(0.055f, 0.075f, 0.068f, 0.62f),
        Canvas->ClipX * 0.58f, Canvas->ClipY * 0.78f,
        Canvas->ClipX * 0.18f, Canvas->ClipY * 0.14f);
    DrawText(TEXT("ACT / تفاعل"), FLinearColor::White,
        Canvas->ClipX * 0.60f, Canvas->ClipY * 0.81f,
        GEngine->GetSmallFont(), Scale, false);
    DrawRect(FLinearColor(0.055f, 0.075f, 0.068f, 0.62f),
        Canvas->ClipX * 0.78f, Canvas->ClipY * 0.78f,
        Canvas->ClipX * 0.18f, Canvas->ClipY * 0.14f);
    DrawText(TEXT("CAR / مركبة"), FLinearColor::White,
        Canvas->ClipX * 0.80f, Canvas->ClipY * 0.81f,
        GEngine->GetSmallFont(), Scale, false);
}
