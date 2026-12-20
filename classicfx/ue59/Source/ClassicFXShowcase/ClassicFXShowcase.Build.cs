using UnrealBuildTool;

public class ClassicFXShowcase : ModuleRules
{
    public ClassicFXShowcase(ReadOnlyTargetRules target) : base(target)
    {
        if (target.Version.MajorVersion != 5 || target.Version.MinorVersion != 9)
        {
            throw new BuildException("ClassicFXShowcase requires Unreal Engine 5.9.");
        }
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "ProceduralMeshComponent" });
        PrivateDependencyModuleNames.AddRange(new[] { "ImageCore", "ImageWrapper" });
    }
}
