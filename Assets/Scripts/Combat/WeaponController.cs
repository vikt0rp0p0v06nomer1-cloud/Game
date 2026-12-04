using UnityEngine;

public sealed class WeaponController : MonoBehaviour
{
    [SerializeField] Camera aimCamera;
    [SerializeField] float roundsPerMinute = 540f;
    [SerializeField] float range = 120f;
    [SerializeField] int damage = 25;
    [SerializeField] int magazineSize = 30;
    [SerializeField] int reserveAmmo = 120;
    [SerializeField] float reloadDuration = 1.65f;
    int ammoInMagazine = 30;
    bool reloading;
    public int AmmoInMagazine => ammoInMagazine;
    public int ReserveAmmo => reserveAmmo;
    [SerializeField] ParticleSystem muzzleFlash;
    [SerializeField] AudioSource shotAudio;\n    [SerializeField] WeaponMotion weaponMotion;
    float nextShot;
    bool firing;

    public void SetFiring(bool value) => firing = value;

    void Awake()
    {
        if (aimCamera == null) aimCamera = Camera.main;
    }

    void Update()
    {
        if (reloading) return;
        if (firing && Time.time >= nextShot && ammoInMagazine > 0)
        {
            nextShot = Time.time + 60f / Mathf.Max(roundsPerMinute, 1f);
            Fire();
        }
    }

    public void Fire()
    {
        if (aimCamera == null) return;
        if (muzzleFlash != null) muzzleFlash.Play();\n        if (weaponMotion != null) weaponMotion.Kick();
        if (shotAudio != null) shotAudio.Play();

        var ray = aimCamera.ViewportPointToRay(new Vector3(0.5f, 0.5f, 0f));
        if (Physics.Raycast(ray, out var hit, range))
        {
            var target = hit.collider.GetComponentInParent<TargetDummy>();
            if (target != null) target.ApplyDamage(damage);
        }
    }
}
