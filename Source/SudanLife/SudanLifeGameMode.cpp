#include "SudanLifeGameMode.h"

#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "SudanLifeAmbientCharacter.h"
#include "SudanLifeDistrictBlockout.h"
#include "SudanLifeHUD.h"
#include "SudanLifeMissionActor.h"
#include "SudanLifePlayerCharacter.h"
#include "SudanLifeVehiclePawn.h"

ASudanLifeGameMode::ASudanLifeGameMode()
{
    DefaultPawnClass = ASudanLifePlayerCharacter::StaticClass();
    HUDClass = ASudanLifeHUD::StaticClass();
}

void ASudanLifeGameMode::BeginPlay()
{
    Super::BeginPlay();
    UWorld* World = GetWorld();
    if (!World)
    {
        return;
    }

    World->SpawnActor<ASudanLifeDistrictBlockout>(
        ASudanLifeDistrictBlockout::StaticClass(), FVector::ZeroVector, FRotator::ZeroRotator);
    World->SpawnActor<ASudanLifeMissionActor>(
        ASudanLifeMissionActor::StaticClass(), FVector::ZeroVector, FRotator::ZeroRotator);

    World->SpawnActor<ASudanLifeVehiclePawn>(
        ASudanLifeVehiclePawn::StaticClass(),
        FVector(-1080.0f, -250.0f, 80.0f), FRotator::ZeroRotator);

    const FVector PlayerStart(-1400.0f, -250.0f, 100.0f);
    for (FConstPlayerControllerIterator It = World->GetPlayerControllerIterator(); It; ++It)
    {
        APlayerController* Controller = It->Get();
        if (!Controller)
        {
            continue;
        }

        ASudanLifePlayerCharacter* Character =
            Cast<ASudanLifePlayerCharacter>(Controller->GetPawn());
        if (!Character)
        {
            Character = World->SpawnActor<ASudanLifePlayerCharacter>(
                ASudanLifePlayerCharacter::StaticClass(), PlayerStart, FRotator::ZeroRotator);
            if (Character)
            {
                Controller->Possess(Character);
            }
        }
        else
        {
            Character->SetActorLocation(PlayerStart);
        }
    }

    const FVector NpcPositions[] = {
        FVector(-1300.0f, -350.0f, 0.0f),
        FVector(-1750.0f, -350.0f, 0.0f),
        FVector(1300.0f, -350.0f, 0.0f),
        FVector(1500.0f, -350.0f, 0.0f)
    };
    const FLinearColor OutfitColors[] = {
        FLinearColor(0.31f, 0.44f, 0.35f),
        FLinearColor(0.63f, 0.38f, 0.24f),
        FLinearColor(0.77f, 0.70f, 0.56f),
        FLinearColor(0.30f, 0.39f, 0.52f)
    };
    for (int32 Index = 0; Index < UE_ARRAY_COUNT(NpcPositions); ++Index)
    {
        if (ASudanLifeAmbientCharacter* Npc = World->SpawnActor<ASudanLifeAmbientCharacter>(
            ASudanLifeAmbientCharacter::StaticClass(), NpcPositions[Index], FRotator::ZeroRotator))
        {
            Npc->SetOutfitColor(OutfitColors[Index]);
            Npc->SetPatrolPoints(
                NpcPositions[Index], NpcPositions[Index] + FVector(0, 110.0f, 0));
        }
    }
}
