using UnrealBuildTool;

public class GeneralFXBuilderEditorTarget : TargetRules
{
    public GeneralFXBuilderEditorTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("GeneralFXBuilder");
    }
}
