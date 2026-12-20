using UnrealBuildTool;

public class ClassicFXShowcaseTarget : TargetRules
{
    public ClassicFXShowcaseTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("ClassicFXShowcase");
    }
}
