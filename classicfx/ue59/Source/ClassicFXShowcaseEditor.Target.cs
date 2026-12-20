using UnrealBuildTool;

public class ClassicFXShowcaseEditorTarget : TargetRules
{
    public ClassicFXShowcaseEditorTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("ClassicFXShowcase");
    }
}
