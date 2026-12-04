using UnityEngine;
using UnityEngine.EventSystems;

public sealed class HoldActionButton : MonoBehaviour, IPointerDownHandler, IPointerUpHandler, IPointerClickHandler
{
    public enum ActionType { Fire, Sprint, Jump, Reload, Aim }
    [SerializeField] ActionType action;
    [SerializeField] FirstPersonController player;
    [SerializeField] WeaponController weapon;

    public void OnPointerDown(PointerEventData eventData)
    {
        if (action == ActionType.Sprint) player?.SetSprinting(true);
        if (action == ActionType.Fire) weapon?.SetFiring(true);
        if (action == ActionType.Aim) weapon?.SetAiming(true);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        if (action == ActionType.Sprint) player?.SetSprinting(false);
        if (action == ActionType.Fire) weapon?.SetFiring(false);
        if (action == ActionType.Aim) weapon?.SetAiming(false);
    }

    public void OnPointerClick(PointerEventData eventData)
    {
        if (action == ActionType.Jump) player?.QueueJump();
        if (action == ActionType.Reload) weapon?.Reload();
    }
}
