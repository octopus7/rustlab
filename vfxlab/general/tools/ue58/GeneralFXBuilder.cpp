#include "GeneralFXBuilder.h"
#include "Modules/ModuleManager.h"
#include "NiagaraSystem.h"
#include "NiagaraNodeParameterMapBase.h"
#include "NiagaraEmitter.h"
#include "NiagaraScript.h"
#include "NiagaraSystemFactoryNew.h"
#include "NiagaraEmitterFactoryNew.h"
#include "NiagaraGraph.h"
#include "NiagaraNodeCustomHlsl.h"
#include "NiagaraNodeInput.h"
#include "NiagaraNodeOutput.h"
#include "NiagaraScriptSource.h"
#include "NiagaraEditorUtilities.h"
#include "NiagaraSpriteRendererProperties.h"
#include "NiagaraMeshRendererProperties.h"
#include "NiagaraMeshRendererMeshProperties.h"
#include "NiagaraDataInterfaceTexture.h"
#include "ViewModels/Stack/NiagaraStackGraphUtilities.h"

#include "NiagaraEmitterHandle.h"
#include "ViewModels/Stack/NiagaraParameterHandle.h"
#include "Engine/Texture2D.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInterface.h"
#include "EdGraph/EdGraphSchema.h"
#include "UObject/SavePackage.h"
#include "AssetRegistry/AssetRegistryModule.h"
#include "Misc/FileHelper.h"
#include "Misc/PackageName.h"

IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, GeneralFXBuilder, "GeneralFXBuilder");

namespace WorldFX
{
    using Type = FNiagaraTypeDefinition;
    namespace Stack = FNiagaraStackGraphUtilities;
    constexpr EObjectFlags AssetFlags = RF_Public | RF_Standalone | RF_Transactional;

    template <class T> T* Asset(const FString& Folder, const FString& Name)
    {
        UPackage* Package = CreatePackage(*(Folder / Name));
        Package->FullyLoad();
        return NewObject<T>(Package, FName(*Name), AssetFlags);
    }

    bool Persist(UObject* Object)
    {
        UPackage* Package = Object->GetOutermost();
        FAssetRegistryModule::AssetCreated(Object);
        Object->MarkPackageDirty();
        FSavePackageArgs Args;
        Args.TopLevelFlags = RF_Public | RF_Standalone;
        FString Target =
            FPackageName::LongPackageNameToFilename(Package->GetName(), FPackageName::GetAssetPackageExtension());
        return UPackage::SavePackage(Package, Object, *Target, Args);
    }

    struct Port
    {
        FName Pin;
        FName Parameter;
        Type DataType;
    };

    static UEdGraphNode* GraphNode(UNiagaraGraph* Graph, UClass* Class, int32 X, int32 Y)
    {
        UEdGraphNode* Node = NewObject<UEdGraphNode>(Graph, Class, NAME_None, RF_Transactional);
        Graph->AddNode(Node, false, false);
        Node->CreateNewGuid();
        Node->NodePosX = X;
        Node->NodePosY = Y;
        Node->PostPlacedNewNode();
        return Node;
    }

    UEdGraphPin* Pin(UEdGraphNode* Node, EEdGraphPinDirection Direction, FName Tag = NAME_None)
    {
        if (!Node) return nullptr;
        for (UEdGraphPin* P : Node->Pins)
            if (P && P->Direction == Direction && (Tag.IsNone() || Tag == P->PinName)) return P;
        UE_LOG(LogTemp, Warning, TEXT("General VFX Missing %s:%s"), *Node->GetName(), *Tag.ToString());
        return nullptr;
    }

    bool Wire(UEdGraphNode* A, UEdGraphNode* B, FName Output = NAME_None, FName Input = NAME_None)
    {
        UEdGraphPin* Out = Pin(A, EGPD_Output, Output);
        UEdGraphPin* In = Pin(B, EGPD_Input, Input);
        if (Out && In && A->GetSchema()->TryCreateConnection(Out, In)) return true;
        UE_LOG(LogTemp, Error, TEXT("General VFX Cannot connect %s.%s to %s.%s"), *A->GetName(), *Output.ToString(),
               *B->GetName(), *Input.ToString());
        return false;
    }

    UNiagaraScript* MakeModule(const FString& Folder, const FString& Name, const FString& Code,
                               const TArray<Port>& Reads, const TArray<Port>& Writes)
    {
        auto* Script = Asset<UNiagaraScript>(Folder, Name);
        Script->SetUsage(ENiagaraScriptUsage::Module);
        Script->CheckVersionDataAvailable();
        auto* Metadata = Script->GetLatestScriptData();
        Metadata->ModuleUsageBitmask = 1 << int32(ENiagaraScriptUsage::ParticleUpdateScript);
        Metadata->Category = FText::FromString(TEXT("General VFX"));
        auto* Source = NewObject<UNiagaraScriptSource>(Script, NAME_None, RF_Transactional);
        auto* Graph = NewObject<UNiagaraGraph>(Source, NAME_None, RF_Transactional);
        Source->NodeGraph = Graph;

        auto* In = CastChecked<UNiagaraNodeInput>(GraphNode(Graph, UNiagaraNodeInput::StaticClass(), -1500, 0));
        In->Usage = ENiagaraInputNodeUsage::Parameter;
        In->Input = FNiagaraVariable(Type::GetParameterMapDef(), TEXT("MapIn"));
        auto* Out = CastChecked<UNiagaraNodeOutput>(GraphNode(Graph, UNiagaraNodeOutput::StaticClass(), 950, 0));
        Out->SetUsage(ENiagaraScriptUsage::Module);
        Out->Outputs.Emplace(Type::GetParameterMapDef(), TEXT("Output"));

        auto* GetClass = LoadClass<UEdGraphNode>(nullptr, TEXT("/Script/NiagaraEditor.NiagaraNodeParameterMapGet"));
        auto* SetClass = LoadClass<UEdGraphNode>(nullptr, TEXT("/Script/NiagaraEditor.NiagaraNodeParameterMapSet"));
        if (!GetClass || !SetClass) return nullptr;
        // Get and Set are editor-only subclasses with no exported StaticClass().
        UEdGraphNode* Get = GraphNode(Graph, GetClass, -1200, 180);
        UEdGraphNode* Set = GraphNode(Graph, SetClass, 530, 0);
        auto* Math =
            CastChecked<UNiagaraNodeCustomHlsl>(GraphNode(Graph, UNiagaraNodeCustomHlsl::StaticClass(), -770, 180));
        Math->Signature.bRequiresExecPin = false;
        Math->Signature.bRequiresContext = false;
        for (const Port& R : Reads)
            Math->Signature.Inputs.Emplace(R.DataType, R.Pin);
        for (const Port& W : Writes)
            Math->Signature.Outputs.Emplace(W.DataType, W.Pin);
        auto* Body = FindFProperty<FStrProperty>(Math->GetClass(), TEXT("CustomHlsl"));
        if (!Body) return nullptr;
        Body->SetPropertyValue_InContainer(Math, Code);
        TArray<UEdGraphNode*> Nodes = {In, Out, Get, Set, Math};
        for (UEdGraphNode* Node : Nodes)
            Node->AllocateDefaultPins();
        if (!Wire(In, Get) || !Wire(In, Set) || !Wire(Set, Out)) return nullptr;

        for (const Port& R : Reads)
        {
            Stack::AddNewVariableToParameterMapNode(static_cast<UNiagaraNodeParameterMapBase*>(Get), false,
                                                    FNiagaraVariable(R.DataType, R.Parameter));
            if (!Wire(Get, Math, R.Parameter, R.Pin)) return nullptr;
        }
        for (const Port& W : Writes)
        {
            Stack::AddNewVariableToParameterMapNode(static_cast<UNiagaraNodeParameterMapBase*>(Set), true,
                                                    FNiagaraVariable(W.DataType, W.Parameter));
            if (!Wire(Math, Set, W.Pin, W.Parameter)) return nullptr;
        }
        Graph->NotifyGraphChanged();
        Script->SetLatestSource(Source);
        return Script;
    }

    UEdGraphPin& Override(UNiagaraNodeFunctionCall* Node, const FName& Name, const Type& DataType)
    {
        auto Param = FNiagaraParameterHandle::CreateModuleParameterHandle(Name);
        auto Handle = FNiagaraParameterHandle::CreateAliasedModuleParameterHandle(Param, Node);
        return Stack::GetOrCreateStackFunctionInputOverridePin(*Node, Handle, DataType, FGuid(), FGuid());
    }

    UNiagaraNodeFunctionCall* AddModule(UNiagaraNodeOutput* Output, const TCHAR* Path)
    {
        if (auto* Module = LoadObject<UNiagaraScript>(nullptr, Path))
            return Stack::AddScriptModuleToStack(Module, *Output);
        return nullptr;
    }

    bool AddMeshes(UNiagaraEmitter* Emitter, const FString& Id, const FString& Design, const FString& Folder,
                   int32 Count, int32 Tag)
    {
        auto* Props = NewObject<UNiagaraMeshRendererProperties>(Emitter, NAME_None, RF_Transactional);
        Props->Meshes.Reset();
        Props->RendererVisibility = Tag;
        Props->SortOrderHint = Tag == 8 ? 9 : 1;
        Props->SortMode = Tag == 6 ? ENiagaraSortMode::None : ENiagaraSortMode::ViewDepth;
        FString Suffix = Tag == 6 ? TEXT("_Solid") : Tag == 7 ? TEXT("_Veil") : TEXT("_Hot");
        auto* Surface = LoadObject<UMaterialInterface>(nullptr, *(Folder / (TEXT("M_") + Id + Suffix)));
        if (!Surface) return false;
        Props->bOverrideMaterials = true;
        Props->OverrideMaterials.Reset();
        Props->OverrideMaterials.AddDefaulted_GetRef().ExplicitMat = Surface;
        for (int32 Slot = 0; Slot < Count; ++Slot)
        {
            FString Model = Id + FString::Printf(TEXT("_mesh%d_Zup_cm"), Slot);
            auto* Mesh = LoadObject<UStaticMesh>(nullptr, *(Design / Model));
            if (!Mesh) return false;
            Props->Meshes.AddDefaulted_GetRef().Mesh = Mesh;
        }
        Emitter->AddRenderer(Props, Emitter->GetLatestEmitterData()->Version.VersionGuid);
        return true;
    }

    bool AddSprites(UNiagaraEmitter* Emitter, const FString& Id, const FString& Folder)
    {

        auto* Props = NewObject<UNiagaraSpriteRendererProperties>(Emitter, NAME_None, RF_Transactional);
        Props->Material = LoadObject<UMaterialInterface>(nullptr, *(Folder / (TEXT("M_") + Id + TEXT("_Sheet"))));
        if (!Props->Material) return false;
        // The sheet material computes beam and plane vertices, selects UVs and
        // blends adjacent tiles. Keep the renderer grid at 1x1.
        Props->SubImageSize = FVector2D(1, 1);
        Props->bSubImageBlend = false;
        Props->SortOrderHint = 5;
        Props->PixelCoverageMode = ENiagaraRendererPixelCoverageMode::Disabled;
        Props->bSortOnlyWhenTranslucent = false;
        Props->FacingMode = ENiagaraSpriteFacingMode::FaceCamera;
        Props->Alignment = ENiagaraSpriteAlignment::Unaligned;
        Props->SortMode = ENiagaraSortMode::ViewDepth;
        Props->RendererVisibility = 0;
        Emitter->AddRenderer(Props, Emitter->GetLatestEmitterData()->Version.VersionGuid);
        return true;
    }

    bool Validate(UNiagaraSystem* System)
    {
        if (!System || System->GetEmitterHandles().IsEmpty()) return false;
        System->WaitForCompilationComplete(true, false);
        return System->IsValid() && System->IsReadyToRun();
    }
} // namespace WorldFX

bool UGeneralFXBuilder::VerifySystem(const FString& Id)
{
    const FString System = TEXT("/Game/GeneralVFX/Systems") / Id / (TEXT("NS_") + Id);
    return WorldFX::Validate(LoadObject<UNiagaraSystem>(nullptr, *System));
}

FString UGeneralFXBuilder::BuildSystem(const FString& Id, int32 Count, int32 Meshes, bool Sprites,
                                       const TArray<int32>& MeshTags, FVector BoundsMin, FVector BoundsMax,
                                       const TArray<FString>& Layers)
{
    using namespace WorldFX;
    const FString Design = TEXT("/Game/GeneralVFX/World") / Id;
    const FString Root = TEXT("/Game/GeneralVFX/Systems") / Id;
    const FString Name = TEXT("NS_") + Id;
    if (Count <= 0 || Meshes < 0 || Layers.Num() == 0 || (!Sprites && MeshTags.IsEmpty()))
        return TEXT("Missing render data");
    if (FPackageName::DoesPackageExist(Root / Name) || FPackageName::DoesPackageExist(Root / (TEXT("NM_Play_") + Id)))
        return TEXT("Use an empty builder project");
    auto* Texture = LoadObject<UTexture2D>(nullptr, *(Design / (Id + TEXT("_motion"))));
    if (!Texture) return TEXT("No motion map");

    FString Code;
    if (!FFileHelper::LoadFileToString(Code, *(FPaths::ProjectDir() / TEXT("Playback.hlsl")))) return TEXT("No shader");
    const Type TextureClass(UNiagaraDataInterfaceTexture::StaticClass());
    TArray<Port> Reads = {
        {TEXT("ParticleNumber"), TEXT("Particles.UniqueID"), Type::GetIntDef()},
        {TEXT("Elapsed"), TEXT("Emitter.Age"), Type::GetFloatDef()},
        {TEXT("Playhead"), TEXT("User.TimeSeconds"), Type::GetFloatDef()},
        {TEXT("SelectLayer"), TEXT("User.SoloLayer"), Type::GetIntDef()},
        {TEXT("ColourMultiplier"), TEXT("User.Tint"), Type::GetColorDef()},
        {TEXT("Brightness"), TEXT("User.Intensity"), Type::GetFloatDef()},
        {TEXT("MotionMap"), TEXT("Module.MotionMap"), TextureClass},
    };
    TArray<Port> Writes = {
        {TEXT("LocationCm"), TEXT("Particles.Position"), Type::GetPositionDef()},
        {TEXT("Colour"), TEXT("Particles.Color"), Type::GetColorDef()},
        {TEXT("Dimensions"), TEXT("Particles.SpriteSize"), Type::GetVec2Def()},
        {TEXT("Tile"), TEXT("Particles.SubImageIndex"), Type::GetFloatDef()},
        {TEXT("SpinDegrees"), TEXT("Particles.SpriteRotation"), Type::GetFloatDef()},
        {TEXT("DrawGroup"), TEXT("Particles.VisibilityTag"), Type::GetIntDef()},
        {TEXT("AxisUp"), TEXT("Particles.SpriteAlignment"), Type::GetVec3Def()},
        {TEXT("AxisFacing"), TEXT("Particles.SpriteFacing"), Type::GetVec3Def()},
        {TEXT("ObjectRotation"), TEXT("Particles.MeshOrientation"), Type::GetQuatDef()},
        {TEXT("ObjectScale"), TEXT("Particles.Scale"), Type::GetVec3Def()},
        {TEXT("ObjectModel"), TEXT("Particles.MeshIndex"), Type::GetIntDef()},
        {TEXT("FxControl"), TEXT("Particles.DynamicMaterialParameter"), Type::GetVec4Def()},
        {TEXT("CenterTime"), TEXT("Particles.DynamicMaterialParameter1"), Type::GetVec4Def()},
        {TEXT("ModelPose"), TEXT("Particles.DynamicMaterialParameter2"), Type::GetVec4Def()},
        {TEXT("ModelShape"), TEXT("Particles.DynamicMaterialParameter3"), Type::GetVec4Def()},
        {TEXT("Keep"), TEXT("Particles.Alive"), Type::GetBoolDef()},
    };
    FString Weights;
    TArray<FNiagaraVariable> UserLayers;
    for (int32 I = 0; I < Layers.Num(); ++I)
    {
        if (Layers[I].IsEmpty()) continue;
        const FName Slot(*FString::Printf(TEXT("Gain%d"), I));
        const FName Param(*(TEXT("User.") + Layers[I]));
        Reads.Add({Slot, Param, Type::GetFloatDef()});
        UserLayers.Emplace(Type::GetFloatDef(), Param);
        Weights += FString::Printf(TEXT("if (LayerIndex == %d) layerGain = Gain%d;\n"), I, I);
    }
    Code.ReplaceInline(TEXT("// LAYER_WEIGHTS"), *Weights);
    auto* Play = MakeModule(Root, TEXT("NM_Play_") + Id, Code, Reads, Writes);
    if (!Play) return TEXT("Module build failed");
    auto* System = Asset<UNiagaraSystem>(Root, Name);
    UNiagaraSystemFactoryNew::InitializeSystem(System, true);

    // A baked clip has no free-running particles outside the four-second
    // interval. End it explicitly, including GPU emitters with pending readback.
    bool bOnce = false, bStop = false;
    auto* StateGraph =
        CastChecked<UNiagaraScriptSource>(System->GetSystemUpdateScript()->GetSource(FGuid()))->NodeGraph.Get();
    for (UEdGraphNode* N : TArray<TObjectPtr<UEdGraphNode>>(StateGraph->Nodes))
    {
        auto* LifeCycle = Cast<UNiagaraNodeFunctionCall>(N);
        if (!LifeCycle || LifeCycle->GetFunctionName() != TEXT("SystemState")) continue;
        for (UEdGraphPin* P : LifeCycle->Pins)
        {
            // UE 5.8 Niagara SystemState static switches.
            if (P->PinName == FName(TEXT("Loop Behavior")))
            {
                P->DefaultValue = TEXT("NewEnumerator1");
                bOnce = true;
            }
            if (P->PinName == FName(TEXT("Inactive Response")))
            {
                P->DefaultValue = TEXT("NewEnumerator1");
                bStop = true;
            }
        }
        Override(LifeCycle, TEXT("Loop Duration"), Type::GetFloatDef()).DefaultValue = TEXT("4.0");
    }
    if (!bOnce || !bStop) return TEXT("Unexpected SystemState layout");
    auto& User = System->GetExposedParameters();
    User.SetParameterValue<float>(1.f, FNiagaraVariable(Type::GetFloatDef(), TEXT("User.Intensity")), true);
    User.SetParameterValue<float>(-1.f, FNiagaraVariable(Type::GetFloatDef(), TEXT("User.TimeSeconds")), true);
    User.SetParameterValue<int32>(-1, FNiagaraVariable(Type::GetIntDef(), TEXT("User.SoloLayer")), true);

    User.SetParameterValue<FLinearColor>(FLinearColor::White, FNiagaraVariable(Type::GetColorDef(), TEXT("User.Tint")),
                                         true);
    for (const FNiagaraVariable& Weight : UserLayers)
        User.SetParameterValue<float>(1.f, Weight, true);
    auto* Template =
        NewObject<UNiagaraEmitter>(GetTransientPackage(), FName(*(TEXT("Tracks_") + Id)), RF_Transactional);
    UNiagaraEmitterFactoryNew::InitializeEmitter(Template, false);
    auto* Def = Template->GetLatestEmitterData();
    Def->bLocalSpace = true;
    Def->SimTarget = ENiagaraSimTarget::GPUComputeSim;
    Def->CalculateBoundsMode = ENiagaraEmitterCalculateBoundMode::Fixed;
    Def->FixedBounds = FBox(BoundsMin, BoundsMax);
    Def->InterpolatedSpawnMode = ENiagaraInterpolatedSpawnMode::RunUpdateScript;
    auto* Graph = CastChecked<UNiagaraScriptSource>(Def->GraphSource)->NodeGraph.Get();
    auto* EmitOutput = Graph->FindEquivalentOutputNode(ENiagaraScriptUsage::EmitterUpdateScript);
    auto* SimOutput = Graph->FindEquivalentOutputNode(ENiagaraScriptUsage::ParticleUpdateScript);
    if (!EmitOutput || !SimOutput) return TEXT("Missing stack");
    auto* State = AddModule(EmitOutput, TEXT("/Niagara/Modules/Emitter/EmitterState.EmitterState"));
    auto* Burst =
        AddModule(EmitOutput, TEXT("/Niagara/Modules/Emitter/SpawnBurst_Instantaneous.SpawnBurst_Instantaneous"));
    if (!Burst || !State) return TEXT("No default Niagara modules");
    Override(Burst, TEXT("Spawn Count"), Type::GetIntDef()).DefaultValue = FString::FromInt(Count);
    Override(State, TEXT("Loop Duration"), Type::GetFloatDef()).DefaultValue = TEXT("4.0");
    auto* Module = Stack::AddScriptModuleToStack(Play, *SimOutput);
    if (!Module) return TEXT("No particle playback");
    auto& Input = Override(Module, TEXT("MotionMap"), TextureClass);
    UNiagaraDataInterface* Bound = nullptr;
    Stack::SetDataInterfaceValueForFunctionInput(Input, UNiagaraDataInterfaceTexture::StaticClass(), TEXT("MotionMap"),
                                                 Bound);
    auto* Map = Cast<UNiagaraDataInterfaceTexture>(Bound);
    if (!Map) return TEXT("No binding");
    Map->Texture = Texture;
    if (Sprites && !AddSprites(Template, Id, Root)) return TEXT("Missing sprite sheet material");
    for (int32 Tag : MeshTags)
    {
        // 6=opaque, 7=translucent, 8=additive. Must match Playback.hlsl.
        if (Tag < 6 || Tag > 8 || Meshes == 0 || !AddMeshes(Template, Id, Design, Root, Meshes, Tag))
            return TEXT("Missing model or material");
    }
    FNiagaraEditorUtilities::AddEmitterToSystem(*System, *Template, Def->Version.VersionGuid);
    if (System->GetEmitterHandles().IsEmpty()) return TEXT("Empty");
    auto* Instance = System->GetEmitterHandles()[0].GetEmitterData();
    Instance->RemoveParent();
    System->RequestCompile(true);
    if (!Validate(System)) return TEXT("Compile failed");
    if (!Persist(Play) || !Persist(System)) return TEXT("Cannot save");
    return TEXT("Saved");
}
