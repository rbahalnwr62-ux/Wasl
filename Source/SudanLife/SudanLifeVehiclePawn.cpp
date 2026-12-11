#include "SudanLifeVehiclePawn.h"

#include "Camera/CameraComponent.h"
#include "Components/BoxComponent.h"
#include "Components/InputComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/Engine.h"
#include "Engine/GameViewportClient.h"
#include "Engine/StaticMesh.h"
#include "EngineUtils.h"
#include "Engine/World.h"
#include "GameFramework/Character.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/SpringArmComponent.h"
#include "Materials/MaterialInterface.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "SudanLifeHUD.h"
#include "SudanLifeMissionActor.h"
#include "UObject/ConstructorHelpers.h"

ASudanLifeVehiclePawn::ASudanLifeVehiclePawn()
{
    PrimaryActorTick.bCanEverTick = true;
    CollisionRoot = CreateDefaultSubobject<UBoxComponent>(TEXT("CollisionRoot"));
    SetRootComponent(CollisionRoot);
    CollisionRoot->SetBoxExtent(FVector(140.0f, 75.0f, 55.0f));
    CollisionRoot->SetCollisionProfileName(TEXT("Pawn"));

    VehicleBody = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("VehicleBody"));
    VehicleBody->SetupAttachment(CollisionRoot);
    VehicleBody->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    VehicleBody->SetRelativeLocation(FVector(0, 0, -5));
    VehicleBody->SetRelativeScale3D(FVector(2.7f, 1.45f, 0.72f));

    CabinVisual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("CabinVisual"));
    CabinVisual->SetupAttachment(CollisionRoot);
    CabinVisual->SetRelativeLocation(FVector(-8, 0, 27));
    CabinVisual->SetRelativeScale3D(FVector(1.38f, 1.05f, 0.58f));
    CabinVisual->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    GlassVisual = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("GlassVisual"));
    GlassVisual->SetupAttachment(CollisionRoot);
    GlassVisual->SetRelativeLocation(FVector(-8, 0, 39));
    GlassVisual->SetRelativeScale3D(FVector(1.12f, 0.94f, 0.28f));
    GlassVisual->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    for (int32 Index = 0; Index < 4; ++Index)
    {
        const FName WheelName(*FString::Printf(TEXT("Wheel%d"), Index));
        UStaticMeshComponent* Wheel =
            CreateDefaultSubobject<UStaticMeshComponent>(WheelName);
        Wheel->SetupAttachment(CollisionRoot);
        const float X = Index < 2 ? -88.0f : 88.0f;
        const float Y = Index % 2 == 0 ? -69.0f : 69.0f;
        Wheel->SetRelativeLocation(FVector(X, Y, -28.0f));
        Wheel->SetRelativeScale3D(FVector(0.34f, 0.20f, 0.34f));
        Wheel->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        WheelVisuals.Add(Wheel);
    }

    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(CollisionRoot);
    CameraBoom->TargetArmLength = 650.0f;
    CameraBoom->bEnableCameraLag = true;
    CameraBoom->CameraLagSpeed = 6.0f;
    CameraBoom->SetRelativeLocation(FVector(0, 0, 95));
    CameraBoom->SetRelativeRotation(FRotator(-14, 0, 0));
    CameraBoom->bUsePawnControlRotation = false;

    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
    FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);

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

void ASudanLifeVehiclePawn::BeginPlay()
{
    Super::BeginPlay();
    if (CubeMesh)
    {
        VehicleBody->SetStaticMesh(CubeMesh);
        CabinVisual->SetStaticMesh(CubeMesh);
        GlassVisual->SetStaticMesh(CubeMesh);
    }
    if (SphereMesh)
    {
        for (UStaticMeshComponent* Wheel : WheelVisuals)
        {
            Wheel->SetStaticMesh(SphereMesh);
        }
    }
    if (BaseMaterial)
    {
        UMaterialInstanceDynamic* Material =
            UMaterialInstanceDynamic::Create(BaseMaterial, this);
        Material->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.68f, 0.49f, 0.19f, 1.0f));
        VehicleBody->SetMaterial(0, Material);

        UMaterialInstanceDynamic* CabinMaterial =
            UMaterialInstanceDynamic::Create(BaseMaterial, this);
        CabinMaterial->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.74f, 0.56f, 0.25f, 1.0f));
        CabinVisual->SetMaterial(0, CabinMaterial);

        UMaterialInstanceDynamic* GlassMaterial =
            UMaterialInstanceDynamic::Create(BaseMaterial, this);
        GlassMaterial->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.15f, 0.29f, 0.32f, 1.0f));
        GlassVisual->SetMaterial(0, GlassMaterial);

        UMaterialInstanceDynamic* TireMaterial =
            UMaterialInstanceDynamic::Create(BaseMaterial, this);
        TireMaterial->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.08f, 0.08f, 0.07f, 1.0f));
        for (UStaticMeshComponent* Wheel : WheelVisuals)
        {
            Wheel->SetMaterial(0, TireMaterial);
        }
    }
}

void ASudanLifeVehiclePawn::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    const float TargetThrottle = FMath::Abs(ThrottleInput) > KINDA_SMALL_NUMBER
        ? ThrottleInput : TouchThrottle;
    const float TargetSteering = FMath::Abs(SteeringInput) > KINDA_SMALL_NUMBER
        ? SteeringInput : TouchSteering;

    Speed = FMath::FInterpTo(Speed, TargetThrottle * 1250.0f, DeltaSeconds, 1.8f);
    const float SpeedFactor = FMath::Clamp(FMath::Abs(Speed) / 650.0f, 0.18f, 1.0f);
    AddActorLocalRotation(FRotator(0, TargetSteering * 72.0f * SpeedFactor * DeltaSeconds, 0));
    const FVector Offset = GetActorForwardVector() * Speed * DeltaSeconds;
    FHitResult Hit;
    AddActorWorldOffset(Offset, true, &Hit);
    if (Hit.IsValidBlockingHit())
    {
        Speed = 0.0f;
    }
}

void ASudanLifeVehiclePawn::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);
    PlayerInputComponent->BindAxis(TEXT("MoveForward"), this, &ASudanLifeVehiclePawn::SetThrottle);
    PlayerInputComponent->BindAxis(TEXT("MoveRight"), this, &ASudanLifeVehiclePawn::SetSteering);
    PlayerInputComponent->BindAction(TEXT("EnterVehicle"), IE_Pressed,
        this, &ASudanLifeVehiclePawn::ExitVehicle);
    PlayerInputComponent->BindAction(TEXT("Interact"), IE_Pressed,
        this, &ASudanLifeVehiclePawn::Interact);
    PlayerInputComponent->BindTouch(IE_Pressed, this, &ASudanLifeVehiclePawn::TouchStarted);
    PlayerInputComponent->BindTouch(IE_Repeat, this, &ASudanLifeVehiclePawn::TouchMoved);
    PlayerInputComponent->BindTouch(IE_Released, this, &ASudanLifeVehiclePawn::TouchReleased);
}

void ASudanLifeVehiclePawn::Enter(ACharacter* Character)
{
    if (!Character)
    {
        return;
    }

    APlayerController* Controller = Cast<APlayerController>(Character->GetController());
    if (!Controller)
    {
        return;
    }

    DriverCharacter = Character;
    Character->SetActorHiddenInGame(true);
    Character->SetActorEnableCollision(false);
    Controller->Possess(this);
}

void ASudanLifeVehiclePawn::ExitVehicle()
{
    if (!DriverCharacter)
    {
        return;
    }

    APlayerController* Controller = Cast<APlayerController>(GetController());
    if (!Controller)
    {
        return;
    }

    const FVector ExitLocation = GetActorLocation()
        + GetActorRightVector() * 210.0f + FVector(0, 0, 100.0f);
    DriverCharacter->SetActorLocation(ExitLocation);
    DriverCharacter->SetActorHiddenInGame(false);
    DriverCharacter->SetActorEnableCollision(true);
    Controller->Possess(DriverCharacter);
    DriverCharacter = nullptr;
    Speed = 0.0f;
}

void ASudanLifeVehiclePawn::Interact()
{
    if (!GetWorld())
    {
        return;
    }

    for (TActorIterator<ASudanLifeMissionActor> It(GetWorld()); It; ++It)
    {
        if (It->InteractAt(GetActorLocation()))
        {
            return;
        }
    }
}

void ASudanLifeVehiclePawn::SetThrottle(float Value)
{
    ThrottleInput = FMath::Clamp(Value, -1.0f, 1.0f);
}

void ASudanLifeVehiclePawn::SetSteering(float Value)
{
    SteeringInput = FMath::Clamp(Value, -1.0f, 1.0f);
}

void ASudanLifeVehiclePawn::TouchStarted(ETouchIndex::Type Finger, FVector Location)
{
    FVector2D ViewportSize;
    if (GEngine && GEngine->GameViewport)
    {
        GEngine->GameViewport->GetViewportSize(ViewportSize);
    }
    else
    {
        return;
    }

    if (Location.X > ViewportSize.X * 0.55f && Location.Y > ViewportSize.Y * 0.58f)
    {
        if (Location.X > ViewportSize.X * 0.76f)
        {
            ExitVehicle();
        }
        else if (Location.X > ViewportSize.X * 0.55f)
        {
            Interact();
        }
        return;
    }

    if (Location.X < ViewportSize.X * 0.50f && Location.Y > ViewportSize.Y * 0.50f)
    {
        bHasDrivingTouch = true;
        DrivingTouch = Finger;
        DrivingTouchStart = FVector2D(Location.X, Location.Y);
        TouchThrottle = 0.0f;
        TouchSteering = 0.0f;
    }
}

void ASudanLifeVehiclePawn::TouchMoved(ETouchIndex::Type Finger, FVector Location)
{
    if (!bHasDrivingTouch || Finger != DrivingTouch)
    {
        return;
    }

    const FVector2D Delta(Location.X, Location.Y);
    const FVector2D Normalized = (Delta - DrivingTouchStart) / 135.0f;
    TouchSteering = FMath::Clamp(Normalized.X, -1.0f, 1.0f);
    TouchThrottle = FMath::Clamp(-Normalized.Y, -1.0f, 1.0f);
}

void ASudanLifeVehiclePawn::TouchReleased(ETouchIndex::Type Finger, FVector Location)
{
    if (bHasDrivingTouch && Finger == DrivingTouch)
    {
        bHasDrivingTouch = false;
        TouchThrottle = 0.0f;
        TouchSteering = 0.0f;
    }
}
