using UnrealBuildTool;

public class SudanLifeEditorTarget : TargetRules
{
    public SudanLifeEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_6;
        ExtraModuleNames.Add("SudanLife");
    }
}
