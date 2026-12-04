#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.UI;
using UnityEngine.EventSystems;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using System.IO;
using System.Reflection;

public static class CreateMERCENARYDemo
{
    [MenuItem("MERCENARY/Generate Winter Test Scene")]
    public static void Generate()
    {
        EnsureURP();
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
            barrier.transform.position = new Vector3((i % 4) * 6f - 9f, 0.8f, 7f + (i / 4) * 9f);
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
        player.transform.position = new Vector3(0f, 0f, -18f);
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
        var cameraData = cameraObject.AddComponent<UniversalAdditionalCameraData>();
        cameraData.renderPostProcessing = true;
        cameraData.antialiasing = AntialiasingMode.FastApproximateAntialiasing;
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

        // Original modern modular assault-rifle silhouette: receiver, handguard, barrel,
        // adjustable stock, optic, rail hardware, magazine and grip.
        var weaponRoot = new GameObject("MERCENARY Modular Assault Rifle");
        weaponRoot.transform.SetParent(cameraPivot.transform, false);
        weaponRoot.transform.localPosition = new Vector3(0.28f, -0.25f, 0.55f);
        weaponRoot.transform.localRotation = Quaternion.identity;

        var gunmetal = MakeMaterial("Weapon Gunmetal", new Color(0.045f, 0.055f, 0.062f), 0.88f, 0.62f);
        var polymer = MakeMaterial("Weapon Polymer", new Color(0.075f, 0.085f, 0.078f), 0.12f, 0.28f);
        var steel = MakeMaterial("Weapon Steel", new Color(0.24f, 0.27f, 0.29f), 0.92f, 0.72f);
        var opticGlass = MakeMaterial("Optic Lens", new Color(0.035f, 0.16f, 0.19f), 0.65f, 0.9f);

        MakeWeaponPart(weaponRoot.transform, "Upper Receiver", PrimitiveType.Cube, new Vector3(0f, 0f, 0.02f), new Vector3(0.17f, 0.15f, 0.42f), gunmetal);
        MakeWeaponPart(weaponRoot.transform, "Lower Receiver", PrimitiveType.Cube, new Vector3(0f, -0.105f, -0.015f), new Vector3(0.145f, 0.095f, 0.31f), polymer);
        MakeWeaponPart(weaponRoot.transform, "Free Float Handguard", PrimitiveType.Cube, new Vector3(0f, 0.005f, 0.39f), new Vector3(0.145f, 0.13f, 0.38f), polymer);
        MakeWeaponPart(weaponRoot.transform, "Barrel", PrimitiveType.Cylinder, new Vector3(0f, 0.015f, 0.69f), new Vector3(0.027f, 0.19f, 0.027f), steel, Quaternion.Euler(90f, 0f, 0f));
        MakeWeaponPart(weaponRoot.transform, "Muzzle Brake", PrimitiveType.Cylinder, new Vector3(0f, 0.015f, 0.89f), new Vector3(0.045f, 0.045f, 0.045f), gunmetal, Quaternion.Euler(90f, 0f, 0f));
        MakeWeaponPart(weaponRoot.transform, "Adjustable Stock", PrimitiveType.Cube, new Vector3(0f, -0.015f, -0.34f), new Vector3(0.16f, 0.15f, 0.28f), polymer);
        MakeWeaponPart(weaponRoot.transform, "Stock Buffer Tube", PrimitiveType.Cylinder, new Vector3(0f, -0.015f, -0.17f), new Vector3(0.045f, 0.045f, 0.18f), steel, Quaternion.Euler(90f, 0f, 0f));
        MakeWeaponPart(weaponRoot.transform, "Magazine", PrimitiveType.Cube, new Vector3(0f, -0.245f, 0.02f), new Vector3(0.105f, 0.24f, 0.16f), polymer, Quaternion.Euler(-7f, 0f, 0f));
        MakeWeaponPart(weaponRoot.transform, "Pistol Grip", PrimitiveType.Cube, new Vector3(0f, -0.22f, -0.105f), new Vector3(0.095f, 0.22f, 0.105f), polymer, Quaternion.Euler(-12f, 0f, 0f));
        MakeWeaponPart(weaponRoot.transform, "Optic Mount", PrimitiveType.Cube, new Vector3(0f, 0.105f, 0.12f), new Vector3(0.075f, 0.055f, 0.15f), steel);
        MakeWeaponPart(weaponRoot.transform, "Compact Red Dot Optic", PrimitiveType.Cube, new Vector3(0f, 0.17f, 0.12f), new Vector3(0.11f, 0.09f, 0.13f), gunmetal);
        MakeWeaponPart(weaponRoot.transform, "Optic Lens", PrimitiveType.Cube, new Vector3(0f, 0.17f, 0.19f), new Vector3(0.075f, 0.052f, 0.008f), opticGlass);
        MakeWeaponPart(weaponRoot.transform, "Top Picatinny Rail", PrimitiveType.Cube, new Vector3(0f, 0.09f, 0.38f), new Vector3(0.07f, 0.018f, 0.48f), steel);
        MakeWeaponPart(weaponRoot.transform, "Left Accessory Rail", PrimitiveType.Cube, new Vector3(-0.082f, 0.005f, 0.39f), new Vector3(0.018f, 0.045f, 0.31f), steel);
        MakeWeaponPart(weaponRoot.transform, "Right Accessory Rail", PrimitiveType.Cube, new Vector3(0.082f, 0.005f, 0.39f), new Vector3(0.018f, 0.045f, 0.31f), steel);
        MakeWeaponPart(weaponRoot.transform, "Front Sight", PrimitiveType.Cube, new Vector3(0f, 0.105f, 0.61f), new Vector3(0.025f, 0.075f, 0.035f), steel);
        MakeWeaponPart(weaponRoot.transform, "Charging Handle", PrimitiveType.Cube, new Vector3(0f, 0.085f, -0.08f), new Vector3(0.11f, 0.025f, 0.055f), steel);
        MakeWeaponPart(weaponRoot.transform, "Trigger Guard", PrimitiveType.Cube, new Vector3(0f, -0.17f, 0.04f), new Vector3(0.09f, 0.018f, 0.1f), steel);

        var weaponMotion = weaponRoot.AddComponent<WeaponMotion>();
        var motionSerialized = new SerializedObject(weaponMotion);
        motionSerialized.FindProperty("player").objectReferenceValue = player.GetComponent<FirstPersonController>();
        motionSerialized.ApplyModifiedPropertiesWithoutUndo();
        var weapon = player.AddComponent<WeaponController>();
        var weaponSerialized = new SerializedObject(weapon);
        weaponSerialized.FindProperty("aimCamera").objectReferenceValue = cameraObject.GetComponent<Camera>();
        weaponSerialized.FindProperty("weaponMotion").objectReferenceValue = weaponRoot.GetComponent<WeaponMotion>();
        weaponSerialized.ApplyModifiedPropertiesWithoutUndo();

        // Damageable training targets.
        for (int i = 0; i < 4; i++)
        {
            var target = GameObject.CreatePrimitive(PrimitiveType.Capsule);
            target.name = "Training Target " + (i + 1);
            target.transform.position = new Vector3(-1.5f + i * 1f, 1f, 13f);
            target.transform.localScale = new Vector3(0.8f, 1f, 0.8f);
            target.GetComponent<Renderer>().sharedMaterial = warning;
            target.AddComponent<TargetDummy>();
        }

        // Mobile HUD: left movement stick, right look area, fire, jump and sprint.
        var eventSystem = new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));
        var canvasObject = new GameObject("Mobile HUD", typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
        var canvas = canvasObject.GetComponent<Canvas>();
        canvas.renderMode = RenderMode.ScreenSpaceOverlay;
        canvasObject.GetComponent<CanvasScaler>().uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
        canvasObject.GetComponent<CanvasScaler>().referenceResolution = new Vector2(1920f, 1080f);
        canvasObject.GetComponent<CanvasScaler>().matchWidthOrHeight = 0.5f;

        var lookArea = MakeHudImage("Right Look Area", canvasObject.transform, new Vector2(0.42f, 0f), new Vector2(1f, 1f),
            new Vector2(0f, 0f), new Vector2(0f, 0f), new Color(1f, 1f, 1f, 0.015f));
        var look = lookArea.AddComponent<TouchLookArea>();
        var lookSerialized = new SerializedObject(look);
        lookSerialized.FindProperty("player").objectReferenceValue = playerScript;
        lookSerialized.ApplyModifiedPropertiesWithoutUndo();

        var stick = MakeHudImage("Move Joystick", canvasObject.transform, new Vector2(0.035f, 0.06f), new Vector2(0.22f, 0.36f),
            Vector2.zero, Vector2.zero, new Color(0.05f, 0.08f, 0.1f, 0.42f));
        var stickHandle = MakeHudImage("Joystick Handle", stick.transform, new Vector2(0.25f, 0.25f), new Vector2(0.75f, 0.75f),
            Vector2.zero, Vector2.zero, new Color(0.75f, 0.84f, 0.9f, 0.5f));
        var joystick = stick.AddComponent<VirtualJoystick>();
        var joySerialized = new SerializedObject(joystick);
        joySerialized.FindProperty("background").objectReferenceValue = stick.GetComponent<RectTransform>();
        joySerialized.FindProperty("handle").objectReferenceValue = stickHandle.GetComponent<RectTransform>();
        joySerialized.FindProperty("player").objectReferenceValue = playerScript;
        joySerialized.ApplyModifiedPropertiesWithoutUndo();

        MakeActionButton(canvasObject.transform, "FIRE", new Vector2(0.82f, 0.12f), new Vector2(0.12f, 0.19f),
            HoldActionButton.ActionType.Fire, playerScript, weapon);
        MakeActionButton(canvasObject.transform, "JUMP", new Vector2(0.69f, 0.28f), new Vector2(0.075f, 0.12f),
            HoldActionButton.ActionType.Jump, playerScript, weapon);
        MakeActionButton(canvasObject.transform, "RUN", new Vector2(0.08f, 0.48f), new Vector2(0.075f, 0.12f),
            HoldActionButton.ActionType.Sprint, playerScript, weapon);
        MakeActionButton(canvasObject.transform, "RELOAD", new Vector2(0.82f, 0.39f), new Vector2(0.09f, 0.1f),
            HoldActionButton.ActionType.Reload, playerScript, weapon);
        MakeActionButton(canvasObject.transform, "ADS", new Vector2(0.69f, 0.12f), new Vector2(0.075f, 0.12f),
            HoldActionButton.ActionType.Aim, playerScript, weapon);
        MakeAmmoCounter(canvasObject.transform, weapon);
        MakeCrosshair(canvasObject.transform);

        var postVolumeObject = new GameObject("Global Cinematic Volume");
        var volume = postVolumeObject.AddComponent<Volume>();
        volume.isGlobal = true;
        volume.priority = 1f;
        AssetDatabase.DeleteAsset("Assets/Settings/MERCENARY_PostFX.asset");
        var profile = ScriptableObject.CreateInstance<VolumeProfile>();
        var bloom = profile.Add<Bloom>(true);
        bloom.intensity.value = 0.18f;
        bloom.threshold.value = 1.1f;
        var color = profile.Add<ColorAdjustments>(true);
        color.postExposure.value = 0.1f;
        color.contrast.value = 12f;
        color.saturation.value = -8f;
        var vignette = profile.Add<Vignette>(true);
        vignette.intensity.value = 0.18f;
        vignette.smoothness.value = 0.55f;
        var tone = profile.Add<Tonemapping>(true);
        tone.mode.value = TonemappingMode.ACES;
        volume.sharedProfile = profile;
        AssetDatabase.CreateAsset(profile, "Assets/Settings/MERCENARY_PostFX.asset");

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



    static void EnsureURP()
    {
        const string folder = "Assets/Settings";
        const string rendererPath = "Assets/Settings/MERCENARY_URP_Renderer.asset";
        const string pipelinePath = "Assets/Settings/MERCENARY_URP.asset";
        if (!AssetDatabase.IsValidFolder(folder)) AssetDatabase.CreateFolder("Assets", "Settings");

        var pipeline = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(pipelinePath);
        if (pipeline == null)
        {
            var rendererData = AssetDatabase.LoadAssetAtPath<UniversalRendererData>(rendererPath);
            if (rendererData == null)
            {
                try
                {
                    var factory = typeof(UniversalRenderPipelineAsset).GetMethod(
                        "CreateRendererAsset", BindingFlags.Static | BindingFlags.NonPublic);
                    if (factory != null)
                    {
                        var parameters = factory.GetParameters();
                        object[] args = parameters.Length == 4
                            ? new object[] { pipelinePath, System.Enum.Parse(parameters[1].ParameterType, "UniversalRenderer"), true, "Renderer" }
                            : new object[] { pipelinePath, System.Enum.Parse(parameters[1].ParameterType, "UniversalRenderer") };
                        rendererData = factory.Invoke(null, args) as UniversalRendererData;
                    }
                }
                catch (System.Exception ex)
                {
                    Debug.LogWarning("URP renderer factory fallback: " + ex.Message);
                }
                if (rendererData == null)
                {
                    rendererData = ScriptableObject.CreateInstance<UniversalRendererData>();
                    rendererData.name = "MERCENARY Universal Renderer";
                    AssetDatabase.CreateAsset(rendererData, rendererPath);
                }
            }
            pipeline = UniversalRenderPipelineAsset.Create(rendererData);
            pipeline.name = "MERCENARY URP";
            AssetDatabase.CreateAsset(pipeline, pipelinePath);
        }

        GraphicsSettings.defaultRenderPipeline = pipeline;
        for (int i = 0; i < QualitySettings.names.Length; i++)
        {
            QualitySettings.SetQualityLevel(i, false);
            QualitySettings.renderPipeline = pipeline;
        }
        AssetDatabase.SaveAssets();
    }


    static GameObject MakeWeaponPart(Transform parent, string name, PrimitiveType shape,
        Vector3 localPosition, Vector3 localScale, Material material, Quaternion? localRotation = null)
    {
        var part = GameObject.CreatePrimitive(shape);
        part.name = name;
        part.transform.SetParent(parent, false);
        part.transform.localPosition = localPosition;
        part.transform.localScale = localScale;
        if (localRotation.HasValue) part.transform.localRotation = localRotation.Value;
        var collider = part.GetComponent<Collider>();
        if (collider != null) Object.DestroyImmediate(collider);
        part.GetComponent<Renderer>().sharedMaterial = material;
        return part;
    }

    static GameObject MakeHudImage(string name, Transform parent, Vector2 anchorMin, Vector2 anchorMax,
        Vector2 offsetMin, Vector2 offsetMax, Color color)
    {
        var go = new GameObject(name, typeof(RectTransform), typeof(CanvasRenderer), typeof(Image));
        go.transform.SetParent(parent, false);
        var rect = go.GetComponent<RectTransform>();
        rect.anchorMin = anchorMin;
        rect.anchorMax = anchorMax;
        rect.offsetMin = offsetMin;
        rect.offsetMax = offsetMax;
        var image = go.GetComponent<Image>();
        image.color = color;
        image.raycastTarget = true;
        return go;
    }

    static void MakeActionButton(Transform parent, string label, Vector2 anchor, Vector2 size,
        HoldActionButton.ActionType action, FirstPersonController player, WeaponController weapon)
    {
        var go = MakeHudImage(label + " Button", parent, anchor, anchor, -size * 540f, size * 540f,
            new Color(0.08f, 0.12f, 0.16f, 0.62f));
        var button = go.AddComponent<HoldActionButton>();
        var serialized = new SerializedObject(button);
        serialized.FindProperty("action").enumValueIndex = (int)action;
        serialized.FindProperty("player").objectReferenceValue = player;
        serialized.FindProperty("weapon").objectReferenceValue = weapon;
        serialized.ApplyModifiedPropertiesWithoutUndo();

        var textObject = new GameObject("Label", typeof(RectTransform), typeof(CanvasRenderer), typeof(Text));
        textObject.transform.SetParent(go.transform, false);
        var textRect = textObject.GetComponent<RectTransform>();
        textRect.anchorMin = Vector2.zero;
        textRect.anchorMax = Vector2.one;
        textRect.offsetMin = Vector2.zero;
        textRect.offsetMax = Vector2.zero;
        var text = textObject.GetComponent<Text>();
        text.text = label;
        text.alignment = TextAnchor.MiddleCenter;
        text.font = Resources.GetBuiltinResource<Font>("Arial.ttf");
        text.fontSize = 28;
        text.color = Color.white;
        text.raycastTarget = false;
    }



    static void MakeCrosshair(Transform parent)
    {
        var root = new GameObject("Center Crosshair", typeof(RectTransform));
        root.transform.SetParent(parent, false);
        var rect = root.GetComponent<RectTransform>();
        rect.anchorMin = new Vector2(0.5f, 0.5f);
        rect.anchorMax = new Vector2(0.5f, 0.5f);
        rect.anchoredPosition = Vector2.zero;
        rect.sizeDelta = new Vector2(34f, 34f);

        AddCrosshairPiece(root.transform, "Top", new Vector2(0f, 8f), new Vector2(2f, 8f));
        AddCrosshairPiece(root.transform, "Bottom", new Vector2(0f, -8f), new Vector2(2f, 8f));
        AddCrosshairPiece(root.transform, "Left", new Vector2(-8f, 0f), new Vector2(8f, 2f));
        AddCrosshairPiece(root.transform, "Right", new Vector2(8f, 0f), new Vector2(8f, 2f));
    }

    static void AddCrosshairPiece(Transform parent, string name, Vector2 position, Vector2 size)
    {
        var piece = new GameObject(name, typeof(RectTransform), typeof(CanvasRenderer), typeof(Image));
        piece.transform.SetParent(parent, false);
        var rect = piece.GetComponent<RectTransform>();
        rect.anchorMin = new Vector2(0.5f, 0.5f);
        rect.anchorMax = new Vector2(0.5f, 0.5f);
        rect.anchoredPosition = position;
        rect.sizeDelta = size;
        var image = piece.GetComponent<Image>();
        image.color = new Color(0.92f, 0.97f, 1f, 0.88f);
        image.raycastTarget = false;
    }

    static void MakeAmmoCounter(Transform parent, WeaponController weapon)
    {
        var go = new GameObject("Ammo Counter", typeof(RectTransform), typeof(CanvasRenderer), typeof(Text), typeof(WeaponHUD));
        go.transform.SetParent(parent, false);
        var rect = go.GetComponent<RectTransform>();
        rect.anchorMin = new Vector2(0.82f, 0.78f);
        rect.anchorMax = new Vector2(0.97f, 0.9f);
        rect.offsetMin = Vector2.zero;
        rect.offsetMax = Vector2.zero;
        var text = go.GetComponent<Text>();
        text.font = Resources.GetBuiltinResource<Font>("Arial.ttf");
        text.fontSize = 36;
        text.alignment = TextAnchor.MiddleCenter;
        text.color = Color.white;
        var hud = new SerializedObject(go.GetComponent<WeaponHUD>());
        hud.FindProperty("weapon").objectReferenceValue = weapon;
        hud.FindProperty("ammoText").objectReferenceValue = text;
        hud.ApplyModifiedPropertiesWithoutUndo();
    }

    static Material MakeMaterial(string name, Color color, float metallic, float smoothness)
    {
        var shader = Shader.Find("Universal Render Pipeline/Lit");
        if (shader == null) shader = Shader.Find("Standard");
        string path = "Assets/Settings/" + name.Replace(" ", "_") + ".mat";
        var material = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (material == null)
        {
            material = new Material(shader);
            material.name = name;
            AssetDatabase.CreateAsset(material, path);
        }
        material.shader = shader;
        material.color = color;
        if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", metallic);
        if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", smoothness);
        EditorUtility.SetDirty(material);
        return material;
    }
}
#endif
