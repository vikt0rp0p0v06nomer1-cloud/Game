using UnityEngine;
using UnityEngine.EventSystems;

public sealed class VirtualJoystick : MonoBehaviour, IPointerDownHandler, IDragHandler, IPointerUpHandler
{
    [SerializeField] RectTransform background;
    [SerializeField] RectTransform handle;
    [SerializeField] FirstPersonController player;
    [SerializeField, Range(0.2f, 1f)] float handleRange = 0.65f;
    int pointerId = int.MinValue;

    public void OnPointerDown(PointerEventData eventData)
    {
        if (pointerId != int.MinValue) return;
        pointerId = eventData.pointerId;
        OnDrag(eventData);
    }

    public void OnDrag(PointerEventData eventData)
    {
        if (pointerId != eventData.pointerId || background == null) return;
        if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(
            background, eventData.position, eventData.pressEventCamera, out var local)) return;
        Vector2 half = background.rect.size * 0.5f;
        Vector2 normalized = new Vector2(local.x / Mathf.Max(half.x, 1f), local.y / Mathf.Max(half.y, 1f));
        normalized = Vector2.ClampMagnitude(normalized, 1f);
        if (handle != null) handle.anchoredPosition = normalized * half * handleRange;
        player?.SetMoveInput(normalized);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        if (pointerId != eventData.pointerId) return;
        pointerId = int.MinValue;
        if (handle != null) handle.anchoredPosition = Vector2.zero;
        player?.SetMoveInput(Vector2.zero);
    }
}
