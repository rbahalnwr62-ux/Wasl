#include "SudanLifePlayerCharacter.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/Engine.h"
#include "Engine/GameViewportClient.h"
#include "Engine/StaticMesh.h"
#include "EngineUtils.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/SpringArmComponent.h"
#include "Materials/MaterialInterface.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "SudanLifeMissionActor.h"
#include "SudanLifeVehiclePawn.h"
#include "UObject/ConstructorHelpers.h"

ASudanLifePlayerCharacter::ASudanLifePlayerCharacter()
{
    PrimaryActorTick.bCanEverTick = true;
    GetCapsuleComponent()->InitCapsuleSize(42.0f, 90.0f);
    GetCharacterMovement()->MaxWalkSpeed = 430.0f;
    GetCharacterMovement()->bOrientRotationToMovement = true;
    GetCharacterMovement()->RotationRate = FRotator(0, 520.0f, 0);
    bUseControllerRotationYaw = false;

    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->TargetArmLength = 500.0f;
    CameraBoom->bEnableCameraLag = true;
    CameraBoom->CameraLagSpeed = 8.0f;
    CameraBoom->bEnableCameraRotationLag = true;
    CameraBoom->CameraRotationLagSpeed = 10.0f;
    CameraBoom->SetRelativeLocation(FVector(0, 0, 70));
    CameraBoom->SetRelativeRotation(FRotator(-16, 0, 0));
    CameraBoom->bUsePawnControlRotation = true;

    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
    FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);

    BodyVisual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("BodyVisual"));
    BodyVisual->SetupAttachment(GetCapsuleComponent());
    BodyVisual->SetRelativeLocation(FVector(0, 0, -35));
    BodyVisual->SetRelativeScale3D(FVector(0.55f, 0.42f, 1.15f));
    BodyVisual->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    HeadVisual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("HeadVisual"));
    HeadVisual->SetupAttachment(GetCapsuleComponent());
    HeadVisual->SetRelativeLocation(FVector(0, 0, 40));
    HeadVisual->SetRelativeScale3D(FVector(0.30f, 0.30f, 0.34f));
    HeadVisual->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeAsset(
        TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (CubeAsset.Succeeded())
    {
        CubeMesh = CubeAsset.Object;
    }

    static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereAsset(
        TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    if (SphereAsset.Succeeded())
    {
        SphereMesh = SphereAsset.Object;
    }

    static ConstructorHelpers::FObjectFinder<UMaterialInterface> MaterialAsset(
        TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    if (MaterialAsset.Succeeded())
    {
        BaseMaterial = MaterialAsset.Object;
    }
}

void ASudanLifePlayerCharacter::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (bHasMovementTouch)
    {
        const FRotator YawRotation(0, GetControlRotation().Yaw, 0);
        const FVector Forward = FRotationMatrix(YawRotation).GetUnitAxis(EAxis::X);
        const FVector Right = FRotationMatrix(YawRotation).GetUnitAxis(EAxis::Y);
        AddMovementInput(Forward, -MovementTouch.Y);
        AddMovementInput(Right, MovementTouch.X);
    }
}

void ASudanLifePlayerCharacter::SetupPlayerInputComponent(
    UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);
    PlayerInputComponent->BindAxis(TEXT("MoveForward"),
        this, &ASudanLifePlayerCharacter::MoveForward);
    PlayerInputComponent->BindAxis(TEXT("MoveRight"),
        this, &ASudanLifePlayerCharacter::MoveRight);
    PlayerInputComponent->BindAxis(TEXT("Turn"),
        this, &ASudanLifePlayerCharacter::TurnCamera);
    PlayerInputComponent->BindAxis(TEXT("LookUp"),
        this, &ASudanLifePlayerCharacter::LookCamera);
    PlayerInputComponent->BindAction(TEXT("Interact"), IE_Pressed,
        this, &ASudanLifePlayerCharacter::Interact);
    PlayerInputComponent->BindAction(TEXT("EnterVehicle"), IE_Pressed,
        this, &ASudanLifePlayerCharacter::EnterNearbyVehicle);
    PlayerInputComponent->BindTouch(IE_Pressed,
        this, &ASudanLifePlayerCharacter::TouchStarted);
    PlayerInputComponent->BindTouch(IE_Repeat,
        this, &ASudanLifePlayerCharacter::TouchMoved);
    PlayerInputComponent->BindTouch(IE_Released,
        this, &ASudanLifePlayerCharacter::TouchReleased);
}

void ASudanLifePlayerCharacter::MoveForward(float Value)
{
    if (FMath::IsNearlyZero(Value))
    {
        return;
    }
    const FRotator YawRotation(0, GetControlRotation().Yaw, 0);
    AddMovementInput(FRotationMatrix(YawRotation).GetUnitAxis(EAxis::X), Value);
}

void ASudanLifePlayerCharacter::MoveRight(float Value)
{
    if (FMath::IsNearlyZero(Value))
    {
        return;
    }
    const FRotator YawRotation(0, GetControlRotation().Yaw, 0);
    AddMovementInput(FRotationMatrix(YawRotation).GetUnitAxis(EAxis::Y), Value);
}

void ASudanLifePlayerCharacter::TurnCamera(float Value)
{
    AddControllerYawInput(Value);
}

void ASudanLifePlayerCharacter::LookCamera(float Value)
{
    AddControllerPitchInput(Value);
}

void ASudanLifePlayerCharacter::Interact()
{
    for (TActorIterator<ASudanLifeMissionActor> It(GetWorld()); It; ++It)
    {
        if (It->InteractAt(GetActorLocation()))
        {
            return;
        }
    }
}

void ASudanLifePlayerCharacter::EnterNearbyVehicle()
{
    ASudanLifeVehiclePawn* NearestVehicle = nullptr;
    float NearestDistance = 450.0f;
    for (TActorIterator<ASudanLifeVehiclePawn> It(GetWorld()); It; ++It)
    {
        const float Distance = FVector::Dist2D(GetActorLocation(), It->GetActorLocation());
        if (Distance < NearestDistance)
        {
            NearestDistance = Distance;
            NearestVehicle = *It;
        }
    }
    if (NearestVehicle)
    {
        NearestVehicle->Enter(this);
    }
}

void ASudanLifePlayerCharacter::TouchStarted(ETouchIndex::Type Finger, FVector Location)
{
    FVector2D ViewportSize;
    if (!GEngine || !GEngine->GameViewport)
    {
        return;
    }
    GEngine->GameViewport->GetViewportSize(ViewportSize);

    if (Location.X > ViewportSize.X * 0.58f && Location.Y > ViewportSize.Y * 0.58f)
    {
        if (Location.X > ViewportSize.X * 0.76f)
        {
            EnterNearbyVehicle();
        }
        else if (Location.X > ViewportSize.X * 0.55f)
        {
            Interact();
        }
        return;
    }

    if (Location.X < ViewportSize.X * 0.48f && Location.Y > ViewportSize.Y * 0.48f)
    {
        bHasMovementTouch = true;
        MovementFinger = Finger;
        MovementTouchStart = FVector2D(Location.X, Location.Y);
        MovementTouch = FVector2D::ZeroVector;
    }
    else if (Location.X >= ViewportSize.X * 0.48f
        && Location.Y < ViewportSize.Y * 0.58f)
    {
        bHasCameraTouch = true;
        CameraFinger = Finger;
        CameraTouchLast = FVector2D(Location.X, Location.Y);
    }
}

void ASudanLifePlayerCharacter::TouchMoved(ETouchIndex::Type Finger, FVector Location)
{
    if (bHasMovementTouch && Finger == MovementFinger)
    {
        const FVector2D Delta(Location.X, Location.Y);
        MovementTouch = (Delta - MovementTouchStart) / 140.0f;
        MovementTouch = MovementTouch.GetClampedToMaxSize(1.0f);
    }
    else if (bHasCameraTouch && Finger == CameraFinger)
    {
        const FVector2D Current(Location.X, Location.Y);
        const FVector2D Delta = Current - CameraTouchLast;
        AddControllerYawInput(Delta.X * 0.08f);
        AddControllerPitchInput(-Delta.Y * 0.06f);
        CameraTouchLast = Current;
    }
}

void ASudanLifePlayerCharacter::TouchReleased(ETouchIndex::Type Finger, FVector Location)
{
    if (bHasMovementTouch && Finger == MovementFinger)
    {
        bHasMovementTouch = false;
        MovementTouch = FVector2D::ZeroVector;
    }
    if (bHasCameraTouch && Finger == CameraFinger)
    {
        bHasCameraTouch = false;
    }
}

void ASudanLifePlayerCharacter::BeginPlay()
{
    Super::BeginPlay();
    if (CubeMesh)
    {
        BodyVisual->SetStaticMesh(CubeMesh);
    }
    if (SphereMesh)
    {
        HeadVisual->SetStaticMesh(SphereMesh);
    }
    if (BaseMaterial)
    {
        UMaterialInstanceDynamic* Clothing =
            UMaterialInstanceDynamic::Create(BaseMaterial, this);
        Clothing->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.86f, 0.80f, 0.65f, 1.0f));
        BodyVisual->SetMaterial(0, Clothing);
        UMaterialInstanceDynamic* Skin =
            UMaterialInstanceDynamic::Create(BaseMaterial, this);
        Skin->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.35f, 0.20f, 0.13f, 1.0f));
        HeadVisual->SetMaterial(0, Skin);
    }
}
