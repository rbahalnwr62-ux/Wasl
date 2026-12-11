#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "SudanLifeAmbientCharacter.generated.h"

class UMaterialInterface;
class UStaticMesh;
class UStaticMeshComponent;

UCLASS()
class SUDANLIFE_API ASudanLifeAmbientCharacter : public AActor
{
    GENERATED_BODY()

public:
    ASudanLifeAmbientCharacter();
    virtual void Tick(float DeltaSeconds) override;
    void SetOutfitColor(const FLinearColor& Color);
    void SetPatrolPoints(const FVector& PointA, const FVector& PointB);

private:
    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> Body;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> Head;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> Headwear;

    UPROPERTY()
    TObjectPtr<UStaticMesh> CubeMesh;

    UPROPERTY()
    TObjectPtr<UStaticMesh> SphereMesh;

    UPROPERTY()
    TObjectPtr<UMaterialInterface> BaseMaterial;

    FVector PatrolStart = FVector::ZeroVector;
    FVector PatrolEnd = FVector::ZeroVector;
    bool bWalkingToEnd = true;
};
