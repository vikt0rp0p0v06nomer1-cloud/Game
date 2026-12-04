using UnityEngine;

public sealed class WeaponMotion : MonoBehaviour
{
    [Header("Handling")]
    [SerializeField] FirstPersonController player;
    [SerializeField] Vector3 aimPosition = new Vector3(0.02f, -0.17f, 0.43f);
    [SerializeField] float aimBlendSpeed = 13f;
    [SerializeField] float swayAmount = 0.022f;
    [SerializeField] float bobAmount = 0.026f;
    [SerializeField] float recoilDistance = 0.105f;
    [SerializeField] float returnSpeed = 15f;

    Vector3 hipPosition;
    Vector3 recoilPosition;
    Vector3 recoilRotation;
    float phase;
    float aim;
    bool aiming;
    bool reloading;
    bool sprinting;

    void Awake() => hipPosition = transform.localPosition;

    public void SetAiming(bool value) => aiming = value;
    public void SetSprinting(bool value) => sprinting = value;
    public void SetReloading(bool value) => reloading = value;

    public void Kick()
    {
        recoilPosition.z = -recoilDistance;
        recoilPosition.x = Random.Range(-0.014f, 0.014f);
        recoilPosition.y = 0.022f;
        recoilRotation.x = -3.8f;
        recoilRotation.y = Random.Range(-0.8f, 0.8f);
    }

    void LateUpdate()
    {
        bool running = sprinting || (player != null && player.IsSprinting);
        aim = Mathf.MoveTowards(aim, aiming && !running && !reloading ? 1f : 0f, Time.deltaTime * aimBlendSpeed);
        float movement = player != null && player.IsMoving ? 1f : 0f;
        phase += Time.deltaTime * (running ? 15f : movement > 0.1f ? 10f : 2f);

        float bobScale = (1f - aim * 0.88f) * (running ? 1.65f : movement);
        Vector3 bob = new Vector3(Mathf.Cos(phase) * bobAmount, Mathf.Abs(Mathf.Sin(phase)) * bobAmount, 0f) * bobScale;
        Vector3 sway = new Vector3(Mathf.Sin(phase * 0.5f), Mathf.Cos(phase * 0.5f), 0f) * swayAmount * (1f - aim * 0.8f);

        recoilPosition = Vector3.Lerp(recoilPosition, Vector3.zero, Time.deltaTime * returnSpeed);
        recoilRotation = Vector3.Lerp(recoilRotation, Vector3.zero, Time.deltaTime * returnSpeed);
        Vector3 target = Vector3.Lerp(hipPosition, aimPosition, aim);

        Vector3 reloadOffset = reloading ? new Vector3(0.02f, -0.11f, -0.06f) : Vector3.zero;
        Vector3 reloadTilt = reloading ? new Vector3(24f, 0f, -18f) : Vector3.zero;
        transform.localPosition = target + bob + sway + recoilPosition + reloadOffset;
        transform.localRotation = Quaternion.Euler(reloadTilt + recoilRotation + new Vector3(0f, 0f, running ? -9f : 0f));
    }
}
