using UnityEngine;

[RequireComponent(typeof(CharacterController))]
public sealed class FirstPersonController : MonoBehaviour
{
    [Header("Movement")]
    [SerializeField] float walkSpeed = 4.2f;
    [SerializeField] float sprintSpeed = 6.2f;
    [SerializeField] float gravity = -22f;
    [SerializeField] float jumpHeight = 1.15f;
    [Header("Look")]
    [SerializeField] Transform cameraPivot;
    [SerializeField] float mouseSensitivity = 2.0f;
    [SerializeField] float touchSensitivity = 0.12f;
    [SerializeField] float maxLookAngle = 82f;

    CharacterController controller;
    Vector2 moveInput;
    Vector2 lookInput;
    float pitch;
    float verticalVelocity;
    bool sprinting;
    bool jumpQueued;

    void Awake()
    {
        controller = GetComponent<CharacterController>();
        if (cameraPivot == null && Camera.main != null) cameraPivot = Camera.main.transform;
    }

    // UI joystick and touch-look areas call these methods.
    public bool IsMoving => moveInput.sqrMagnitude > 0.01f;
    public bool IsSprinting => sprinting;
    public void SetMoveInput(Vector2 value) => moveInput = Vector2.ClampMagnitude(value, 1f);
    public void SetLookInput(Vector2 value) => lookInput = value;
    public void SetSprinting(bool value) => sprinting = value;
    public void QueueJump() => jumpQueued = true;

    void Update()
    {
        if (cameraPivot == null) return;

        Vector2 look = lookInput;
#if UNITY_EDITOR || UNITY_STANDALONE
        look += new Vector2(Input.GetAxisRaw("Mouse X"), Input.GetAxisRaw("Mouse Y")) * mouseSensitivity / Mathf.Max(touchSensitivity, 0.001f);
#endif
        pitch = Mathf.Clamp(pitch - look.y * touchSensitivity, -maxLookAngle, maxLookAngle);
        cameraPivot.localRotation = Quaternion.Euler(pitch, 0f, 0f);
        transform.Rotate(Vector3.up, look.x * touchSensitivity, Space.World);
        lookInput = Vector2.zero;

        Vector3 planar = (transform.right * moveInput.x + transform.forward * moveInput.y);
        float speed = sprinting ? sprintSpeed : walkSpeed;
        if (controller.isGrounded && verticalVelocity < 0f) verticalVelocity = -2f;
        if (jumpQueued && controller.isGrounded) verticalVelocity = Mathf.Sqrt(jumpHeight * -2f * gravity);
        jumpQueued = false;
        verticalVelocity += gravity * Time.deltaTime;
        Vector3 velocity = planar * speed + Vector3.up * verticalVelocity;
        controller.Move(velocity * Time.deltaTime);
    }
}
