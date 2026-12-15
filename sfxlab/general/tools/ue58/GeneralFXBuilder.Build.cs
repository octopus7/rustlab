using UnrealBuildTool;
using System.IO;

public class GeneralFXBuilder : ModuleRules
{
    public GeneralFXBuilder(ReadOnlyTargetRules target) : base(target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PrivateDependencyModuleNames.AddRange(new[] {
            "Core", "CoreUObject", "Engine", "UnrealEd", "AssetRegistry",
            "Niagara", "NiagaraCore", "NiagaraEditor", "NiagaraShader",
            "Projects", "RenderCore", "RHI", "Slate", "SlateCore"
        });
        // UE 5.8 exposes the stack utilities but keeps the base class of
        // parameter map nodes in the editor module's private headers.
        PrivateIncludePaths.Add(Path.Combine(GetModuleDirectory("NiagaraEditor"), "Private"));
    }
}
