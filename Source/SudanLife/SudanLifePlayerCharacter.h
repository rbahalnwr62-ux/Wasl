#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "SudanLifePlayerCharacter.generated.h"

class UCameraComponent;
class UStaticMesh;
class UStaticMeshComponent;
class UMaterialInterface;
class USpringArmComponent;

UCLASS()
class SUDANLIFE_API ASudanLifePlayerCharacter : public ACharacter
{
    GENERATED_BODY()

public:
    ASudanLifePlayerCharacter();

    virtual void Tick(float DeltaSeconds) override;
    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

    void Interact();
    void EnterNearbyVehicle();

protected:
    virtual void BeginPlay() override;

private:
    void MoveForward(float Value);
    void MoveRight(float Value);
    void TurnCamera(float Value);
    void LookCamera(float Value);
    void TouchStarted(ETouchIndex::Type Finger, FVector Location);
    void TouchMoved(ETouchIndex::Type Finger, FVector Location);
    void TouchReleased(ETouchIndex::Type Finger, FVector Location);

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<USpringArmComponent> CameraBoom;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UCameraComponent> FollowCamera;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> BodyVisual;

    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UStaticMeshComponent> HeadVisual;

    UPROPERTY()
    TObjectPtr<UStaticMesh> CubeMesh;

    UPROPERTY()
    TObjectPtr<UStaticMesh> SphereMesh;

    UPROPERTY()
    TObjectPtr<UMaterialInterface> BaseMaterial;

    FVector2D MovementTouchStart = FVector2D::ZeroVector;
    FVector2D MovementTouch = FVector2D::ZeroVector;
    FVector2D CameraTouchLast = FVector2D::ZeroVector;
    ETouchIndex::Type MovementFinger = ETouchIndex::Touch1;
    ETouchIndex::Type CameraFinger = ETouchIndex::Touch2;
    bool bHasMovementTouch = false;
    bool bHasCameraTouch = false;
};
