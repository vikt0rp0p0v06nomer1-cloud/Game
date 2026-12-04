using UnityEngine;
using UnityEngine.EventSystems;

public sealed class TouchLookArea : MonoBehaviour, IPointerDownHandler, IDragHandler, IPointerUpHandler
{
    [SerializeField] FirstPersonController player;
    [SerializeField] float sensitivity = 0.12f;
    Vector2 previous;
    int activePointer = int.MinValue;

    public void OnPointerDown(PointerEventData eventData)
    {
        activePointer = eventData.pointerId;
        previous = eventData.position;
    }

    public void OnDrag(PointerEventData eventData)
    {
        if (eventData.pointerId != activePointer || player == null) return;
        Vector2 delta = eventData.position - previous;
        previous = eventData.position;
        player.SetLookInput(delta * sensitivity);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        if (eventData.pointerId != activePointer) return;
        activePointer = int.MinValue;
        player?.SetLookInput(Vector2.zero);
    }
}
