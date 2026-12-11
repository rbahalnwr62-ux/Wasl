#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "SudanLifeMissionActor.generated.h"

class UStaticMesh;
class UStaticMeshComponent;
class UMaterialInterface;

UCLASS()
class SUDANLIFE_API ASudanLifeMissionActor : public AActor
{
    GENERATED_BODY()

public:
    ASudanLifeMissionActor();

    bool InteractAt(const FVector& PlayerLocation);

protected:
    virtual void BeginPlay() override;

private:
    void SetObjective(const FString& Objective, const FString& Hint);
    void SetMarkerVisible(UStaticMeshComponent* Marker, bool bVisible);

    UPROPERTY()
    TObjectPtr<UStaticMeshComponent> PickupMarker;

    UPROPERTY()
    TObjectPtr<UStaticMeshComponent> DeliveryMarker;

    UPROPERTY()
    TObjectPtr<UStaticMesh> SphereMesh;

    UPROPERTY()
    TObjectPtr<UMaterialInterface> MarkerMaterial;

    FVector PickupLocation = FVector(-1400.0f, -250.0f, 90.0f);
    FVector DeliveryLocation = FVector(1450.0f, -500.0f, 90.0f);
    bool bHasParcel = false;
    bool bCompleted = false;
};
