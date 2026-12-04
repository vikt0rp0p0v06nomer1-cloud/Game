using UnityEngine;
using UnityEngine.EventSystems;

public sealed class HoldActionButton : MonoBehaviour, IPointerDownHandler, IPointerUpHandler, IPointerClickHandler
{
    public enum ActionType { Fire, Sprint, Jump }
    [SerializeField] ActionType action;
    [SerializeField] FirstPersonController player;
    [SerializeField] WeaponController weapon;

    public void OnPointerDown(PointerEventData eventData)
    {
        if (action == ActionType.Sprint) player?.SetSprinting(true);
        if (action == ActionType.Fire) weapon?.SetFiring(true);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        if (action == ActionType.Sprint) player?.SetSprinting(false);
        if (action == ActionType.Fire) weapon?.SetFiring(false);
    }

    public void OnPointerClick(PointerEventData eventData)
    {
        if (action == ActionType.Jump) player?.QueueJump();
    }
}
