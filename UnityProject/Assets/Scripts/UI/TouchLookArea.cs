using UnityEngine;
using UnityEngine.EventSystems;

namespace ProjectStrike
{
    public sealed class TouchLookArea : MonoBehaviour, IPointerDownHandler, IPointerUpHandler, IDragHandler
    {
        [SerializeField] private FPSPlayerController player;
        [SerializeField, Min(0f)] private float dragScale = 1f;

        private int activePointerId = int.MinValue;
        private Vector2 previousPosition;

        public void OnPointerDown(PointerEventData eventData)
        {
            if (activePointerId != int.MinValue)
                return;

            activePointerId = eventData.pointerId;
            previousPosition = eventData.position;
        }

        public void OnDrag(PointerEventData eventData)
        {
            if (eventData.pointerId != activePointerId || player == null)
                return;

            Vector2 current = eventData.position;
            Vector2 delta = current - previousPosition;
            previousPosition = current;
            player.AddLookInput(delta * dragScale);
        }

        public void OnPointerUp(PointerEventData eventData)
        {
            if (eventData.pointerId == activePointerId)
                activePointerId = int.MinValue;
        }

        private void OnDisable()
        {
            activePointerId = int.MinValue;
        }
    }
}