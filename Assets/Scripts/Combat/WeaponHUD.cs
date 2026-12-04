using UnityEngine;
using UnityEngine.UI;

public sealed class WeaponHUD : MonoBehaviour
{
    [SerializeField] WeaponController weapon;
    [SerializeField] Text ammoText;

    void Update()
    {
        if (weapon == null || ammoText == null) return;
        ammoText.text = weapon.IsReloading
            ? "RELOADING"
            : weapon.AmmoInMagazine.ToString("00") + " / " + weapon.ReserveAmmo.ToString("000");
    }
}
