using UnityEngine;
public static class MERCENARYQuality
{
    public enum Preset { Low, Balanced, High }
    public static void Apply(Preset preset)
    {
        Application.targetFrameRate = preset == Preset.Low ? 30 : 60;
        QualitySettings.vSyncCount = 0;
        QualitySettings.antiAliasing = preset == Preset.High ? 4 : preset == Preset.Balanced ? 2 : 0;
        QualitySettings.anisotropicFiltering = preset == Preset.Low ? AnisotropicFiltering.Disable : AnisotropicFiltering.Enable;
        QualitySettings.shadowResolution = preset == Preset.High ? ShadowResolution.High : preset == Preset.Balanced ? ShadowResolution.Medium : ShadowResolution.Low;
        QualitySettings.shadowDistance = preset == Preset.High ? 55f : preset == Preset.Balanced ? 32f : 12f;
        QualitySettings.shadowCascades = preset == Preset.High ? 2 : 1;
        QualitySettings.lodBias = preset == Preset.High ? 1.5f : preset == Preset.Balanced ? 1f : 0.65f;
        QualitySettings.maximumLODLevel = preset == Preset.Low ? 1 : 0;
    }
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
    static void ApplyDeviceDefault()
    {
        Preset preset = SystemInfo.systemMemorySize >= 6000 && SystemInfo.processorCount >= 8 ? Preset.Balanced : Preset.Low;
        Apply(preset);
    }
}
