#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "SudanLifeVehiclePawn.generated.h"

class ACharacter;
class UBoxComponent;
class UCameraComponent;
class USpringArmComponent;
class UStaticMesh;
class UStaticMeshComponent;
class UMaterialInterface;

UCLASS()
class SUDANLIFE_API ASudanLifeVehiclePawn : public APawn
{
    GENERATED_BODY()

public:
    ASudanLifeVehiclePawn();

    virtual void Tick(float DeltaSeconds) override;
    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

    void Enter(ACharacter* Character);
    void ExitVehicle();
    void Interact();

protected:
    virtual void BeginPlay() override;

private:
    void SetThrottle(float Value);
    void SetSteering(float Value);
    void TouchStarted(ETouchIndex::Type Finger, FVector Location);
    void TouchMoved(ETouchIndex::Type Finger, FVector Location);
    void TouchReleased(ETouchIndex::Type Finger, FVector Location);

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UBoxComponent> CollisionRoot;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> VehicleBody;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> CabinVisual;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> GlassVisual;

    UPROPERTY(VisibleAnywhere)
    TArray<TObjectPtr<UStaticMeshComponent>> WheelVisuals;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<USpringArmComponent> CameraBoom;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UCameraComponent> FollowCamera;

    UPROPERTY()
    TObjectPtr<ACharacter> DriverCharacter;

    UPROPERTY()
    TObjectPtr<UStaticMesh> CubeMesh;

    UPROPERTY()
    TObjectPtr<UStaticMesh> SphereMesh;

    UPROPERTY()
    TObjectPtr<UMaterialInterface> BaseMaterial;

    float ThrottleInput = 0.0f;
    float SteeringInput = 0.0f;
    float Speed = 0.0f;
    float TouchThrottle = 0.0f;
    float TouchSteering = 0.0f;
    FVector2D DrivingTouchStart = FVector2D::ZeroVector;
    ETouchIndex::Type DrivingTouch = ETouchIndex::Touch1;
    bool bHasDrivingTouch = false;
};
