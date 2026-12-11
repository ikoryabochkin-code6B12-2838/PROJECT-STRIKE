using UnityEngine;

namespace ProjectStrike
{
    [RequireComponent(typeof(Collider))]
    public sealed class TrainingTarget : MonoBehaviour
    {
        [SerializeField] private int points = 10;
        private Renderer targetRenderer;
        private Color originalColor;
        private float flashUntil;
        private static int totalHits;

        public static int TotalHits => totalHits;

        private void Awake()
        {
            targetRenderer = GetComponent<Renderer>();
            if (targetRenderer != null)
                originalColor = targetRenderer.material.color;
        }

        public void Hit()
        {
            totalHits++;
            flashUntil = Time.time + 0.12f;
            TrainingRangeBootstrap.AddScore(points);
        }

        private void Update()
        {
            if (targetRenderer != null && Time.time > flashUntil &&
                targetRenderer.material.color != originalColor)
                targetRenderer.material.color = originalColor;
            else if (targetRenderer != null && Time.time <= flashUntil)
                targetRenderer.material.color = Color.white;
        }

        public static void ResetHits()
        {
            totalHits = 0;
        }
    }
}