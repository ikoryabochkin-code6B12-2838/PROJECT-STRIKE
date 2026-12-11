using UnityEngine;

namespace ProjectStrike
{
    /// <summary>
    /// A harmless moving practice target. It patrols between two points
    /// so the player can practise tracking moving objects.
    /// </summary>
    public sealed class PatrolTrainingBot : MonoBehaviour
    {
        [SerializeField, Min(0.1f)] private float travelSpeed = 1.8f;
        [SerializeField, Min(0.1f)] private float patrolWidth = 3f;
        [SerializeField, Min(0f)] private float bobHeight = 0.08f;
        [SerializeField, Min(0f)] private float bobSpeed = 2f;

        private Vector3 origin;
        private float phase;

        private void Start()
        {
            origin = transform.position;
            phase = Random.Range(0f, Mathf.PI * 2f);
        }

        private void Update()
        {
            float offset = Mathf.Sin(Time.time * travelSpeed) * patrolWidth;
            Vector3 position = origin + Vector3.right * offset;
            position.y += Mathf.Sin(Time.time * bobSpeed + phase) * bobHeight;
            transform.position = position;
        }
    }
}