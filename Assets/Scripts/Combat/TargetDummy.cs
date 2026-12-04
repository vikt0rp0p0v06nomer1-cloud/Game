using UnityEngine;

public sealed class TargetDummy : MonoBehaviour
{
    [SerializeField] int health = 100;
    [SerializeField] Renderer bodyRenderer;
    [SerializeField] Color hitColor = new Color(0.8f, 0.12f, 0.06f);
    Material runtimeMaterial;

    void Awake()
    {
        if (bodyRenderer == null) bodyRenderer = GetComponentInChildren<Renderer>();
        if (bodyRenderer != null) runtimeMaterial = bodyRenderer.material;
    }

    public void ApplyDamage(int amount)
    {
        health -= Mathf.Max(0, amount);
        if (runtimeMaterial != null) runtimeMaterial.color = hitColor;
        if (health <= 0) Destroy(gameObject);
    }
}
