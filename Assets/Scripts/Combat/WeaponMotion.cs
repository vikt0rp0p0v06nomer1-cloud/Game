using UnityEngine;

public sealed class WeaponMotion : MonoBehaviour
{
    [Header("Handling")]
    [SerializeField] FirstPersonController player;
    [SerializeField] Vector3 aimPosition = new Vector3(0.02f, -0.17f, 0.43f);
    [SerializeField] Vector3 hipPosition = new Vector3(0.28f, -0.25f, 0.55f);
    [SerializeField] float aimBlendSpeed = 13f;
    [SerializeField] float swayAmount = 0.022f;
    [SerializeField] float bobAmount = 0.026f;
    [SerializeField] float recoilDistance = 0.105f;
    [SerializeField] float returnSpeed = 15f;

    Vector3 recoil;
    float phase;
    float aim;
    bool aiming;
    bool sprinting;

    void Awake()
    {
        hipPosition = transform.localPosition;
    }

    public void SetAiming(bool value) => aiming = value;
    public void SetSprinting(bool value) => sprinting = value;

    public void Kick()
    {
        recoil.z = -recoilDistance;
        recoil.x = Random.Range(-0.014f, 0.014f);
        recoil.y = 0.022f;
    }

    void LateUpdate()
    {
        aim = Mathf.MoveTowards(aim, aiming && !sprinting ? 1f : 0f, Time.deltaTime * aimBlendSpeed);
        float movement = player != null && player.IsMoving ? 1f : 0f;
        float speed = sprinting ? 15f : movement > 0.1f ? 10f : 2f;
        phase += Time.deltaTime * speed;

        float bobScale = (1f - aim * 0.88f) * (sprinting ? 1.65f : movement);
        Vector3 bob = new Vector3(Mathf.Cos(phase) * bobAmount, Mathf.Abs(Mathf.Sin(phase)) * bobAmount, 0f) * bobScale;
        Vector3 sway = new Vector3(Mathf.Sin(phase * 0.5f), Mathf.Cos(phase * 0.5f), 0f) * swayAmount * (1f - aim * 0.8f);
        recoil = Vector3.Lerp(recoil, Vector3.zero, Time.deltaTime * returnSpeed);

        Vector3 target = Vector3.Lerp(hipPosition, aimPosition, aim);
        transform.localPosition = target + bob + sway + recoil;
        Quaternion hipRotation = Quaternion.Euler(sprinting ? 13f : 0f, 0f, sprinting ? -8f : 0f);
        Quaternion aimRotation = Quaternion.identity;
        transform.localRotation = Quaternion.Slerp(hipRotation, aimRotation, aim);
    }
}
