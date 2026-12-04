using UnityEngine;

public sealed class WeaponController : MonoBehaviour
{
    [SerializeField] Camera aimCamera;
    [SerializeField] WeaponMotion weaponMotion;
    [SerializeField] float roundsPerMinute = 540f;
    [SerializeField] float range = 120f;
    [SerializeField] int damage = 25;
    [SerializeField] int magazineSize = 30;
    [SerializeField] int reserveAmmo = 120;
    [SerializeField] float reloadDuration = 1.65f;
    [SerializeField] ParticleSystem muzzleFlash;
    [SerializeField] AudioSource shotAudio;

    int ammoInMagazine = 30;
    float nextShot;
    bool firing;
    bool reloading;

    public int AmmoInMagazine => ammoInMagazine;
    public int ReserveAmmo => reserveAmmo;
    public bool IsReloading => reloading;

    public void SetFiring(bool value) => firing = value;

    void Awake()
    {
        if (aimCamera == null) aimCamera = Camera.main;
        ammoInMagazine = magazineSize;
    }

    void Update()
    {
        if (reloading) return;
        if (firing && ammoInMagazine <= 0)
        {
            if (reserveAmmo > 0) Reload();
            else firing = false;
            return;
        }
        if (firing && Time.time >= nextShot && ammoInMagazine > 0)
        {
            nextShot = Time.time + 60f / Mathf.Max(roundsPerMinute, 1f);
            Fire();
        }
    }

    public void Fire()
    {
        if (aimCamera == null || reloading || ammoInMagazine <= 0) return;
        ammoInMagazine--;
        if (muzzleFlash != null) muzzleFlash.Play();
        if (weaponMotion != null) weaponMotion.Kick();
        if (shotAudio != null) shotAudio.Play();

        var ray = aimCamera.ViewportPointToRay(new Vector3(0.5f, 0.5f, 0f));
        if (Physics.Raycast(ray, out var hit, range))
        {
            var target = hit.collider.GetComponentInParent<TargetDummy>();
            if (target != null) target.ApplyDamage(damage);
        }
    }

    public void Reload()
    {
        if (!reloading && ammoInMagazine < magazineSize && reserveAmmo > 0)
            StartCoroutine(ReloadRoutine());
    }

    System.Collections.IEnumerator ReloadRoutine()
    {
        reloading = true;
        firing = false;
        yield return new WaitForSeconds(reloadDuration);
        int needed = magazineSize - ammoInMagazine;
        int loaded = Mathf.Min(needed, reserveAmmo);
        ammoInMagazine += loaded;
        reserveAmmo -= loaded;
        reloading = false;
    }
}
