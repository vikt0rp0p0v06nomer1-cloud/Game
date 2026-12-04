#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

public static class MERCENARYAndroidBuild
{
    public static void PerformBuild()
    {
        CreateMERCENARYDemo.Generate();
        AssetDatabase.Refresh();

        PlayerSettings.productName = "MERCENARY";
        PlayerSettings.companyName = "MERCENARY";
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.mercenary.mobile");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel26;
        PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevel35;

        Directory.CreateDirectory("build/Android");
        var options = new BuildPlayerOptions
        {
            scenes = new[] { "Assets/Scenes/MERCENARY_WinterTest.unity" },
            locationPathName = "build/Android/MERCENARY.apk",
            target = BuildTarget.Android,
            options = BuildOptions.None
        };
        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
            throw new System.Exception("MERCENARY Android build failed: " + report.summary.result);
        Debug.Log("MERCENARY APK built: " + report.summary.totalSize + " bytes");
    }
}
#endif
