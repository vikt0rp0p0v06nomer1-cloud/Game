using UnityEngine;
public sealed class WeaponMotion : MonoBehaviour
{
    [SerializeField] float swayAmount = 0.018f;
    [SerializeField] float bobAmount = 0.018f;
    [SerializeField] float recoilDistance = 0.09f;
    [SerializeField] float returnSpeed = 12f;
    Vector3 restPosition;
    Vector3 recoil;
    float phase;
    void Awake() => restPosition = transform.localPosition;
    public void Kick()
    {
        recoil.z = -recoilDistance;
        recoil.x = Random.Range(-0.012f, 0.012f);
        recoil.y = 0.018f;
    }
    void LateUpdate()
    {
        float move = Mathf.Clamp01(new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical")).magnitude);
        phase += Time.deltaTime * (move > 0.1f ? 10f : 2f);
        Vector3 bob = new Vector3(Mathf.Cos(phase) * bobAmount, Mathf.Abs(Mathf.Sin(phase)) * bobAmount, 0f) * move;
        Vector3 sway = new Vector3(-Input.GetAxisRaw("Mouse X"), -Input.GetAxisRaw("Mouse Y"), 0f) * swayAmount;
        recoil = Vector3.Lerp(recoil, Vector3.zero, Time.deltaTime * returnSpeed);
        transform.localPosition = restPosition + bob + sway + recoil;
    }
}
