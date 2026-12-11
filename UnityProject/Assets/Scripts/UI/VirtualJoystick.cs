using UnityEngine;
using UnityEngine.EventSystems;

namespace ProjectStrike
{
    public sealed class VirtualJoystick : MonoBehaviour, IPointerDownHandler, IPointerUpHandler, IDragHandler
    {
        [SerializeField] private RectTransform background;
        [SerializeField] private RectTransform handle;
        [SerializeField] private FPSPlayerController player;
        [SerializeField, Range(0.1f, 1f)] private float handleRange = 0.65f;

        private Vector2 input;

        private void Awake()
        {
            if (background == null)
                background = transform as RectTransform;
            ResetHandle();
        }

        public void OnPointerDown(PointerEventData eventData) => OnDrag(eventData);

        public void OnDrag(PointerEventData eventData)
        {
            if (background == null || handle == null)
                return;

            if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(
                    background, eventData.position, eventData.pressEventCamera, out Vector2 localPoint))
                return;

            Rect rect = background.rect;
            Vector2 halfSize = rect.size * 0.5f;
            Vector2 normalized = new Vector2(
                halfSize.x > 0f ? localPoint.x / halfSize.x : 0f,
                halfSize.y > 0f ? localPoint.y / halfSize.y : 0f);

            input = Vector2.ClampMagnitude(normalized, 1f);
            handle.anchoredPosition = input * (Mathf.Min(halfSize.x, halfSize.y) * handleRange);
            if (player != null)
                player.SetMoveInput(input);
        }

        public void OnPointerUp(PointerEventData eventData)
        {
            input = Vector2.zero;
            ResetHandle();
            if (player != null)
                player.SetMoveInput(Vector2.zero);
        }

        private void ResetHandle()
        {
            if (handle != null)
                handle.anchoredPosition = Vector2.zero;
        }
    }
}