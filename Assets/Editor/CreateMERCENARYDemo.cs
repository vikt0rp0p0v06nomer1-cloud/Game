#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using System.IO;

public static class CreateMERCENARYDemo
{
    [MenuItem("MERCENARY/Generate Winter Test Scene")]
    public static void Generate()
    {
        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var snow = MakeMaterial("Snow", new Color(0.72f, 0.82f, 0.88f), 0.05f, 0.15f);
        var concrete = MakeMaterial("Cold Concrete", new Color(0.22f, 0.28f, 0.31f), 0.25f, 0.45f);
        var metal = MakeMaterial("Dark Military Metal", new Color(0.075f, 0.09f, 0.095f), 0.78f, 0.3f);
        var warning = MakeMaterial("Warning Paint", new Color(0.72f, 0.31f, 0.08f), 0.2f, 0.35f);

        var ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Snowfield";
        ground.transform.localScale = new Vector3(12f, 1f, 12f);
        ground.GetComponent<Renderer>().sharedMaterial = snow;

        // Low industrial cover and a compact training route.
        for (int i = 0; i < 8; i++)
        {
            var barrier = GameObject.CreatePrimitive(PrimitiveType.Cube);
            barrier.name = "Concrete Cover " + (i + 1);
            barrier.transform.position = new Vector3((i % 4) * 5.2f - 7.8f, 0.8f, 7f + (i / 4) * 9f);
            barrier.transform.localScale = new Vector3(3.4f, 1.6f, 0.7f);
            barrier.GetComponent<Renderer>().sharedMaterial = concrete;
        }

        for (int i = 0; i < 5; i++)
        {
            var crate = GameObject.CreatePrimitive(PrimitiveType.Cube);
            crate.name = "Supply Crate " + (i + 1);
            crate.transform.position = new Vector3(-8f + i * 4f, 0.75f, -8f);
            crate.transform.localScale = new Vector3(1.5f, 1.5f, 1.5f);
            crate.GetComponent<Renderer>().sharedMaterial = i % 2 == 0 ? metal : warning;
        }

        var player = new GameObject("Player");
        player.transform.position = new Vector3(0f, 1.1f, -18f);
        var controller = player.AddComponent<CharacterController>();
        controller.height = 1.8f;
        controller.radius = 0.34f;
        controller.center = new Vector3(0f, 0.9f, 0f);

        var cameraPivot = new GameObject("CameraPivot");
        cameraPivot.transform.SetParent(player.transform, false);
        cameraPivot.transform.localPosition = new Vector3(0f, 1.55f, 0f);
        var cameraObject = new GameObject("Main Camera");
        cameraObject.tag = "MainCamera";
        cameraObject.transform.SetParent(cameraPivot.transform, false);
        cameraObject.AddComponent<Camera>();
        cameraObject.AddComponent<AudioListener>();
        cameraObject.GetComponent<Camera>().fieldOfView = 78f;
        player.AddComponent<FirstPersonController>();
        var playerScript = player.GetComponent<FirstPersonController>();
        var serialized = new SerializedObject(playerScript);
        serialized.FindProperty("cameraPivot").objectReferenceValue = cameraPivot.transform;
        serialized.ApplyModifiedPropertiesWithoutUndo();

        var sun = new GameObject("Winter Sun");
        sun.transform.rotation = Quaternion.Euler(38f, -32f, 0f);
        var light = sun.AddComponent<Light>();
        light.type = LightType.Directional;
        light.intensity = 1.15f;
        light.color = new Color(0.78f, 0.86f, 1f);
        light.shadows = LightShadows.Soft;

        var fill = new GameObject("Cold Sky Fill");
        var fillLight = fill.AddComponent<Light>();
        fillLight.type = LightType.Directional;
        fillLight.intensity = 0.28f;
        fillLight.color = new Color(0.48f, 0.62f, 0.82f);
        fill.transform.rotation = Quaternion.Euler(145f, 120f, 0f);

        var snowFx = new GameObject("Snowfall");
        var particles = snowFx.AddComponent<ParticleSystem>();
        var main = particles.main;
        main.startLifetime = 8f;
        main.startSpeed = 1.4f;
        main.startSize = new ParticleSystem.MinMaxCurve(0.025f, 0.07f);
        main.maxParticles = 2200;
        main.simulationSpace = ParticleSystemSimulationSpace.World;
        var emission = particles.emission;
        emission.rateOverTime = 260f;
        var shape = particles.shape;
        shape.shapeType = ParticleSystemShapeType.Box;
        shape.scale = new Vector3(48f, 1f, 48f);
        snowFx.transform.position = new Vector3(0f, 16f, 0f);
        var renderer = snowFx.GetComponent<ParticleSystemRenderer>();
        renderer.renderMode = ParticleSystemRenderMode.Billboard;

        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
        RenderSettings.ambientLight = new Color(0.28f, 0.34f, 0.42f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(0.62f, 0.72f, 0.8f);
        RenderSettings.fogMode = FogMode.ExponentialSquared;
        RenderSettings.fogDensity = 0.008f;

        Directory.CreateDirectory("Assets/Scenes");
        EditorSceneManager.SaveScene(scene, "Assets/Scenes/MERCENARY_WinterTest.unity");
        AssetDatabase.SaveAssets();
        Debug.Log("MERCENARY winter test scene generated.");
    }

    static Material MakeMaterial(string name, Color color, float metallic, float smoothness)
    {
        var shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        var material = new Material(shader);
        material.name = name;
        material.color = color;
        if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", metallic);
        if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", smoothness);
        return material;
    }
}
#endif
