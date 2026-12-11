#include "SudanLifeAmbientCharacter.h"

#include "Components/StaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInterface.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "UObject/ConstructorHelpers.h"

ASudanLifeAmbientCharacter::ASudanLifeAmbientCharacter()
{
    PrimaryActorTick.bCanEverTick = true;
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));

    Body = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Body"));
    Body->SetupAttachment(RootComponent);
    Body->SetRelativeLocation(FVector(0, 0, 45));
    Body->SetRelativeScale3D(FVector(0.58f, 0.42f, 0.90f));
    Body->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    Head = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Head"));
    Head->SetupAttachment(RootComponent);
    Head->SetRelativeLocation(FVector(0, 0, 110));
    Head->SetRelativeScale3D(FVector(0.31f, 0.31f, 0.34f));
    Head->SetCollisionEnabled(ECollisionEnabled::NoCollision);

    Headwear = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Headwear"));
    Headwear->SetupAttachment(RootComponent);
    Headwear->SetRelativeLocation(FVector(0, 0, 132));
    Headwear->SetRelativeScale3D(FVector(0.34f, 0.34f, 0.10f));
    Headwear->SetCollisionEnabled(ECollisionEnabled::NoCollision);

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

    if (CubeMesh)
    {
        Body->SetStaticMesh(CubeMesh);
        Headwear->SetStaticMesh(CubeMesh);
    }
    if (SphereMesh)
    {
        Head->SetStaticMesh(SphereMesh);
    }
}

void ASudanLifeAmbientCharacter::SetOutfitColor(const FLinearColor& Color)
{
    if (!BaseMaterial)
    {
        return;
    }
    UMaterialInstanceDynamic* Material =
        UMaterialInstanceDynamic::Create(BaseMaterial, this);
    Material->SetVectorParameterValue(TEXT("Color"), Color);
    Body->SetMaterial(0, Material);

    UMaterialInstanceDynamic* Skin =
        UMaterialInstanceDynamic::Create(BaseMaterial, this);
    Skin->SetVectorParameterValue(
        TEXT("Color"), FLinearColor(0.35f, 0.20f, 0.13f, 1.0f));
    Head->SetMaterial(0, Skin);

    UMaterialInstanceDynamic* HeadwearMaterial =
        UMaterialInstanceDynamic::Create(BaseMaterial, this);
    HeadwearMaterial->SetVectorParameterValue(
        TEXT("Color"), FLinearColor(0.84f, 0.80f, 0.70f, 1.0f));
    Headwear->SetMaterial(0, HeadwearMaterial);
}

void ASudanLifeAmbientCharacter::SetPatrolPoints(
    const FVector& PointA, const FVector& PointB)
{
    PatrolStart = PointA;
    PatrolEnd = PointB;
}

void ASudanLifeAmbientCharacter::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    const FVector Target = bWalkingToEnd ? PatrolEnd : PatrolStart;
    const FVector Current = GetActorLocation();
    if (FVector::Dist2D(Current, Target) < 35.0f)
    {
        bWalkingToEnd = !bWalkingToEnd;
        return;
    }

    FVector Next = FMath::VInterpConstantTo(Current, Target, DeltaSeconds, 75.0f);
    Next.Z = Current.Z;
    const FVector Direction = Target - Current;
    if (!Direction.IsNearlyZero())
    {
        SetActorRotation(FRotator(0, Direction.Rotation().Yaw, 0));
    }
    SetActorLocation(Next);
}
