#include "SudanLifeDistrictBlockout.h"

#include "Components/BoxComponent.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInterface.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "UObject/ConstructorHelpers.h"

ASudanLifeDistrictBlockout::ASudanLifeDistrictBlockout()
{
    PrimaryActorTick.bCanEverTick = false;
    SceneRoot = CreateDefaultSubobject<USceneComponent>(TEXT("SceneRoot"));
    SetRootComponent(SceneRoot);

    static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeAsset(
        TEXT("/Engine/BasicShapes/Cube.Cube"));
    if (CubeAsset.Succeeded())
    {
        CubeMesh = CubeAsset.Object;
    }

    static ConstructorHelpers::FObjectFinder<UMaterialInterface> MaterialAsset(
        TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    if (MaterialAsset.Succeeded())
    {
        BaseMaterial = MaterialAsset.Object;
    }
}

void ASudanLifeDistrictBlockout::BeginPlay()
{
    Super::BeginPlay();

    AddBox(FVector(0, 0, -30), FVector(44, 44, 0.6f),
        FLinearColor(0.69f, 0.59f, 0.43f), true);

    for (int32 Index = 0; Index < 6; ++Index)
    {
        const float X = -1300.0f + Index * 520.0f;
        AddBox(FVector(X, -350.0f, 2.0f), FVector(5.2f, 2.0f, 0.04f),
            FLinearColor(0.20f, 0.21f, 0.20f));
    }
    AddBox(FVector(780, -350, 8), FVector(4.0f, 2.5f, 0.08f),
        FLinearColor(0.46f, 0.43f, 0.37f), true);

    const FVector2D BlueNile[] = {
        FVector2D(0, 100), FVector2D(430, 310), FVector2D(820, 650),
        FVector2D(1080, 950)
    };
    const FVector2D WhiteNile[] = {
        FVector2D(1080, 950), FVector2D(1020, 450), FVector2D(800, -100),
        FVector2D(680, -700), FVector2D(560, -1500)
    };
    for (int32 Index = 0; Index < UE_ARRAY_COUNT(BlueNile) - 1; ++Index)
    {
        AddRiverStrip(BlueNile[Index], BlueNile[Index + 1], 190.0f, true);
    }
    for (int32 Index = 0; Index < UE_ARRAY_COUNT(WhiteNile) - 1; ++Index)
    {
        if (Index == 2)
        {
            const FVector2D Start = WhiteNile[Index];
            const FVector2D End = WhiteNile[Index + 1];
            const FVector2D Delta = End - Start;
            const float CrossingT = FMath::Clamp((-350.0f - Start.Y) / Delta.Y, 0.0f, 1.0f);
            const float GapT = 165.0f / Delta.Size();
            AddRiverStrip(Start, FMath::Lerp(Start, End, CrossingT - GapT), 190.0f, true);
            AddRiverStrip(FMath::Lerp(Start, End, CrossingT + GapT), End, 190.0f, true);
        }
        else
        {
            AddRiverStrip(WhiteNile[Index], WhiteNile[Index + 1], 190.0f, true);
        }
    }

    AddBox(FVector(780, -350, 12), FVector(4.0f, 1.1f, 0.08f),
        FLinearColor(0.53f, 0.49f, 0.40f));
    AddBox(FVector(780, -350, 17), FVector(4.0f, 0.08f, 0.02f),
        FLinearColor(0.92f, 0.80f, 0.53f));

    const FLinearColor WallColors[] = {
        FLinearColor(0.73f, 0.57f, 0.39f),
        FLinearColor(0.80f, 0.69f, 0.51f),
        FLinearColor(0.64f, 0.53f, 0.40f),
        FLinearColor(0.84f, 0.75f, 0.58f)
    };
    for (int32 Row = 0; Row < 12; ++Row)
    {
        for (int32 Column = 0; Column < 12; ++Column)
        {
            const float X = -1900.0f + Column * 340.0f + (Row % 2) * 55.0f;
            const float Y = -1800.0f + Row * 320.0f;
            if (FMath::Abs(Y + 350.0f) < 150.0f || IsNearRiver(X, Y))
            {
                continue;
            }

            const float Height = 180.0f + ((Row * 7 + Column * 13) % 4) * 65.0f;
            const FVector Size(1.05f + (Column % 3) * 0.18f,
                0.95f + (Row % 2) * 0.2f, Height / 100.0f);
            AddBox(FVector(X, Y, Height / 2.0f), Size,
                WallColors[(Row + Column * 3) % UE_ARRAY_COUNT(WallColors)], true,
                ((Row + Column) % 4) * 3.0f);
            AddBox(FVector(X, Y, Height + 2.0f), FVector(Size.X, Size.Y, 0.06f),
                FLinearColor(0.39f, 0.33f, 0.27f));
        }
    }

    AddBox(FVector(-1700, -250, 90), FVector(2.4f, 1.7f, 1.8f),
        FLinearColor(0.72f, 0.40f, 0.22f), true);
    AddBox(FVector(1700, -500, 90), FVector(2.2f, 1.8f, 1.8f),
        FLinearColor(0.88f, 0.75f, 0.53f), true);
}

UStaticMeshComponent* ASudanLifeDistrictBlockout::AddBox(
    const FVector& Center, const FVector& Scale, const FLinearColor& Color,
    bool bBlockPlayers, float Yaw)
{
    if (!CubeMesh)
    {
        return nullptr;
    }

    UStaticMeshComponent* Component = NewObject<UStaticMeshComponent>(this);
    Component->SetupAttachment(SceneRoot);
    AddInstanceComponent(Component);
    Component->SetMobility(EComponentMobility::Static);
    Component->SetStaticMesh(CubeMesh);
    Component->SetRelativeLocation(Center);
    Component->SetRelativeRotation(FRotator(0, Yaw, 0));
    Component->SetRelativeScale3D(Scale);
    Component->SetCollisionEnabled(
        bBlockPlayers ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
    if (bBlockPlayers)
    {
        Component->SetCollisionProfileName(TEXT("BlockAll"));
    }
    if (BaseMaterial)
    {
        UMaterialInstanceDynamic* Material =
            UMaterialInstanceDynamic::Create(BaseMaterial, Component);
        Material->SetVectorParameterValue(TEXT("Color"), Color);
        Component->SetMaterial(0, Material);
    }
    Component->RegisterComponent();
    return Component;
}

void ASudanLifeDistrictBlockout::AddRiverStrip(
    const FVector2D& Start, const FVector2D& End, float Width, bool bBlockPlayers)
{
    const FVector2D Delta = End - Start;
    const float Length = Delta.Size();
    const float Yaw = FMath::RadiansToDegrees(FMath::Atan2(Delta.Y, Delta.X));
    AddBox(FVector((Start + End).X / 2.0f, (Start + End).Y / 2.0f, 5.0f),
        FVector(Length / 100.0f, Width / 100.0f, 0.08f),
        FLinearColor(0.12f, 0.40f, 0.49f), false, Yaw);

    if (bBlockPlayers)
    {
        UBoxComponent* Barrier = NewObject<UBoxComponent>(this);
        Barrier->SetupAttachment(SceneRoot);
        AddInstanceComponent(Barrier);
        Barrier->SetMobility(EComponentMobility::Static);
        Barrier->SetBoxExtent(FVector(Length / 2.0f, Width / 2.0f, 160.0f));
        Barrier->SetRelativeLocation(FVector(
            (Start + End).X / 2.0f, (Start + End).Y / 2.0f, 160.0f));
        Barrier->SetRelativeRotation(FRotator(0, Yaw, 0));
        Barrier->SetCollisionProfileName(TEXT("BlockAll"));
        Barrier->RegisterComponent();
    }
}

bool ASudanLifeDistrictBlockout::IsNearRiver(float X, float Y) const
{
    const FVector2D Point(X, Y);
    const FVector2D BlueStart(0, 100);
    const FVector2D BlueEnd(1080, 950);
    const FVector2D WhiteStart(1080, 950);
    const FVector2D WhiteEnd(560, -1500);
    const auto ClosestPoint = [&Point](const FVector2D& Start, const FVector2D& End)
    {
        const FVector2D Segment = End - Start;
        const float LengthSquared = Segment.SizeSquared();
        const float T = LengthSquared > KINDA_SMALL_NUMBER
            ? FMath::Clamp(FVector2D::DotProduct(Point - Start, Segment) / LengthSquared, 0.0f, 1.0f)
            : 0.0f;
        return Start + Segment * T;
    };
    const FVector2D BlueProjection = ClosestPoint(BlueStart, BlueEnd);
    const FVector2D WhiteProjection = ClosestPoint(WhiteStart, WhiteEnd);
    return FVector2D::Distance(Point, BlueProjection) < 230.0f
        || FVector2D::Distance(Point, WhiteProjection) < 230.0f;
}
