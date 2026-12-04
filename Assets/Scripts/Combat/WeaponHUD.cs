using UnityEngine;
using UnityEngine.UI;

public sealed class WeaponHUD : MonoBehaviour
{
    [SerializeField] WeaponController weapon;
    [SerializeField] Text ammoText;
    [SerializeField] Color normalColor = Color.white;
    [SerializeField] Color lowAmmoColor = new Color(1f, 0.32f, 0.16f);
    [SerializeField] Color reloadColor = new Color(1f, 0.72f, 0.24f);

    void Update()
    {
        if (weapon == null || ammoText == null) return;
        if (weapon.IsReloading)
        {
            ammoText.text = "RELOADING";
            ammoText.color = reloadColor;
            return;
        }

        ammoText.text = weapon.AmmoInMagazine.ToString("00") + " / " + weapon.ReserveAmmo.ToString("000");
        ammoText.color = weapon.AmmoInMagazine <= 5 ? lowAmmoColor : normalColor;
    }
}
