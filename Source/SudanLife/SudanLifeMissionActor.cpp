#include "SudanLifeMissionActor.h"

#include "Components/StaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "Engine/Engine.h"
#include "EngineUtils.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Materials/MaterialInterface.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "SudanLifeHUD.h"
#include "UObject/ConstructorHelpers.h"

ASudanLifeMissionActor::ASudanLifeMissionActor()
{
    PrimaryActorTick.bCanEverTick = false;
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));

    static ConstructorHelpers::FObjectFinder<UStaticMesh> SphereAsset(
        TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    if (SphereAsset.Succeeded())
    {
        SphereMesh = SphereAsset.Object;
    }

    static ConstructorHelpers::FObjectFinder<UMaterialInterface> BasicMaterial(
        TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    if (BasicMaterial.Succeeded())
    {
        MarkerMaterial = BasicMaterial.Object;
    }

    PickupMarker = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PickupMarker"));
    PickupMarker->SetupAttachment(RootComponent);
    PickupMarker->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    PickupMarker->SetRelativeLocation(PickupLocation);
    PickupMarker->SetRelativeScale3D(FVector(1.25f, 1.25f, 1.25f));

    DeliveryMarker = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("DeliveryMarker"));
    DeliveryMarker->SetupAttachment(RootComponent);
    DeliveryMarker->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    DeliveryMarker->SetRelativeLocation(DeliveryLocation);
    DeliveryMarker->SetRelativeScale3D(FVector(1.25f, 1.25f, 1.25f));
    DeliveryMarker->SetVisibility(false);
}

void ASudanLifeMissionActor::BeginPlay()
{
    Super::BeginPlay();

    if (SphereMesh)
    {
        PickupMarker->SetStaticMesh(SphereMesh);
        DeliveryMarker->SetStaticMesh(SphereMesh);
    }
    if (MarkerMaterial)
    {
        UMaterialInstanceDynamic* PickupMaterial =
            UMaterialInstanceDynamic::Create(MarkerMaterial, this);
        PickupMaterial->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.95f, 0.55f, 0.12f, 1.0f));
        PickupMarker->SetMaterial(0, PickupMaterial);

        UMaterialInstanceDynamic* DeliveryMaterial =
            UMaterialInstanceDynamic::Create(MarkerMaterial, this);
        DeliveryMaterial->SetVectorParameterValue(
            TEXT("Color"), FLinearColor(0.20f, 0.72f, 0.62f, 1.0f));
        DeliveryMarker->SetMaterial(0, DeliveryMaterial);
    }
    SetObjective(TEXT("استلم الطرد من سوق أم درمان | Pick up parcel at Omdurman Market"),
        TEXT("اقترب من العلامة واضغط تفاعل | Approach the marker and press Interact"));
}

bool ASudanLifeMissionActor::InteractAt(const FVector& PlayerLocation)
{
    const FVector Target = bCompleted
        ? PickupLocation : (bHasParcel ? DeliveryLocation : PickupLocation);
    if (FVector::Dist2D(PlayerLocation, Target) > 280.0f)
    {
        return false;
    }

    if (!bHasParcel)
    {
        bHasParcel = true;
        SetMarkerVisible(PickupMarker, false);
        SetMarkerVisible(DeliveryMarker, true);
        SetObjective(TEXT("أوصل الطرد إلى مقهى الخرطوم | Deliver parcel to the Khartoum cafe"),
            TEXT("اعبر النهر من الجسر | Cross the river at the bridge"));
    }
    else if (!bCompleted)
    {
        bCompleted = true;
        SetMarkerVisible(DeliveryMarker, false);
        SetObjective(TEXT("اكتمل التوصيل | Delivery complete"),
            TEXT("ارجع إلى السوق واضغط تفاعل لإعادة المهمة | Return to market to replay"));
    }
    else
    {
        bHasParcel = false;
        bCompleted = false;
        SetMarkerVisible(PickupMarker, true);
        SetMarkerVisible(DeliveryMarker, false);
        SetObjective(TEXT("استلم الطرد من سوق أم درمان | Pick up parcel at Omdurman Market"),
            TEXT("اقترب من العلامة واضغط تفاعل | Approach the marker and press Interact"));
    }
    return true;
}

void ASudanLifeMissionActor::SetObjective(const FString& Objective, const FString& Hint)
{
    if (!GetWorld())
    {
        return;
    }

    for (FConstPlayerControllerIterator It = GetWorld()->GetPlayerControllerIterator(); It; ++It)
    {
        if (APlayerController* Controller = It->Get())
        {
            if (ASudanLifeHUD* SudanHUD = Cast<ASudanLifeHUD>(Controller->GetHUD()))
            {
                SudanHUD->SetObjective(Objective, Hint);
            }
        }
    }
}

void ASudanLifeMissionActor::SetMarkerVisible(UStaticMeshComponent* Marker, bool bVisible)
{
    Marker->SetVisibility(bVisible);
}
