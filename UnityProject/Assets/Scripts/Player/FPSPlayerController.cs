using UnityEngine;

namespace ProjectStrike
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class FPSPlayerController : MonoBehaviour
    {
        [Header("References")]
        [SerializeField] private Transform cameraPivot;

        [Header("Movement")]
        [SerializeField, Min(0f)] private float moveSpeed = 5.2f;
        [SerializeField, Min(0f)] private float gravity = 22f;
        [SerializeField, Min(0f)] private float jumpHeight = 1.1f;

        [Header("Look")]
        [SerializeField, Min(0f)] private float lookSensitivity = 0.12f;
        [SerializeField] private float minPitch = -80f;
        [SerializeField] private float maxPitch = 80f;

        private CharacterController controller;
        private Vector2 moveInput;
        private Vector2 lookInput;
        private float verticalVelocity;
        private float pitch;

        private void Awake()
        {
            controller = GetComponent<CharacterController>();
            if (cameraPivot == null)
                Debug.LogWarning("Assign Camera Pivot in the FPSPlayerController Inspector.", this);
        }

        private void Update()
        {
            ReadEditorInput();
            Move();
            Look();
        }

        private void ReadEditorInput()
        {
#if UNITY_EDITOR || UNITY_STANDALONE
            Vector2 keyboard = new Vector2(
                Input.GetAxisRaw("Horizontal"),
                Input.GetAxisRaw("Vertical"));
            moveInput = Vector2.ClampMagnitude(keyboard, 1f);
            if (Input.GetMouseButton(1))
                lookInput += new Vector2(Input.GetAxis("Mouse X"), Input.GetAxis("Mouse Y")) * 8f;
#endif
        }

        private void Move()
        {
            Vector3 direction = transform.right * moveInput.x + transform.forward * moveInput.y;
            if (direction.sqrMagnitude > 1f)
                direction.Normalize();

            if (controller.isGrounded && verticalVelocity < 0f)
                verticalVelocity = -2f;

            verticalVelocity -= gravity * Time.deltaTime;
            Vector3 velocity = direction * moveSpeed;
            velocity.y = verticalVelocity;
            controller.Move(velocity * Time.deltaTime);
        }

        private void Look()
        {
            if (cameraPivot == null)
                return;

            float yaw = lookInput.x * lookSensitivity;
            float pitchDelta = lookInput.y * lookSensitivity;

            transform.Rotate(0f, yaw, 0f);
            pitch = Mathf.Clamp(pitch - pitchDelta, minPitch, maxPitch);
            cameraPivot.localRotation = Quaternion.Euler(pitch, 0f, 0f);
            lookInput = Vector2.zero;
        }

        public void ConfigureCameraPivot(Transform pivot)
        {
            cameraPivot = pivot;
        }

        public void SetMoveInput(Vector2 value)
        {
            moveInput = Vector2.ClampMagnitude(value, 1f);
        }

        public void AddLookInput(Vector2 delta)
        {
            lookInput += delta;
        }

        public void Jump()
        {
            if (controller.isGrounded)
                verticalVelocity = Mathf.Sqrt(jumpHeight * 2f * gravity);
        }

        public void ClearInput()
        {
            moveInput = Vector2.zero;
            lookInput = Vector2.zero;
        }
    }
}