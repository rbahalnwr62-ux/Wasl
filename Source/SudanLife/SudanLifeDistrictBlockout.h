#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "SudanLifeDistrictBlockout.generated.h"

class UMaterialInterface;
class USceneComponent;
class UStaticMesh;
class UStaticMeshComponent;

UCLASS()
class SUDANLIFE_API ASudanLifeDistrictBlockout : public AActor
{
    GENERATED_BODY()

public:
    ASudanLifeDistrictBlockout();

protected:
    virtual void BeginPlay() override;

private:
    UStaticMeshComponent* AddBox(const FVector& Center, const FVector& Scale,
        const FLinearColor& Color, bool bBlockPlayers = false, float Yaw = 0.0f);
    void AddRiverStrip(const FVector2D& Start, const FVector2D& End,
        float Width, bool bBlockPlayers);
    bool IsNearRiver(float X, float Y) const;

    UPROPERTY()
    TObjectPtr<USceneComponent> SceneRoot;

    UPROPERTY()
    TObjectPtr<UStaticMesh> CubeMesh;

    UPROPERTY()
    TObjectPtr<UMaterialInterface> BaseMaterial;
};
