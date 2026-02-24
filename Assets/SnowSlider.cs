using UnityEngine;
using UnityEngine.UI;

public class SnowSlider : MonoBehaviour
{
    public Slider slider;
    public Material[] materials;
    public string propertyName = "_SnowThreshold";

    void Start()
    {
        slider.minValue = 0f;
        slider.maxValue = 1f;
        slider.onValueChanged.AddListener(OnSliderChanged);
    }

    void OnSliderChanged(float value)
    {
        foreach (Material mat in materials)
        {
            mat.SetFloat(propertyName, value);
        }
    }
}