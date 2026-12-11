using UnityEngine;

namespace ProjectStrike
{
    /// <summary>
    /// Lightweight, generated humanoid avatar for networked players.
    /// Uses smooth capsule/sphere meshes so it works without external model packs.
    /// </summary>
    public sealed class StylizedPlayerAvatar : MonoBehaviour
    {
        private Transform leftArm;
        private Transform rightArm;
        private Transform leftLeg;
        private Transform rightLeg;
        private Vector3 previousPosition;
        private float animationClock;

        public static GameObject Create(string displayName, string team)
        {
            GameObject root = new GameObject("Player Avatar - " + displayName);
            StylizedPlayerAvatar avatar = root.AddComponent<StylizedPlayerAvatar>();
            avatar.Build(team == "alpha"
                ? new Color(0.16f, 0.39f, 0.68f)
                : new Color(0.62f, 0.29f, 0.14f));
            return root;
        }

        private void Build(Color uniform)
        {
            previousPosition = transform.position;
            Color dark = new Color(0.075f, 0.09f, 0.105f);
            Color vest = Color.Lerp(uniform, dark, 0.32f);
            Color helmet = Color.Lerp(uniform, dark, 0.18f);
            Color skin = new Color(0.72f, 0.55f, 0.41f);

            // Legs and boots
            leftLeg = Part("Left Leg", PrimitiveType.Capsule,
                new Vector3(-0.19f, -0.48f, 0f), new Vector3(0.19f, 0.53f, 0.21f), uniform).transform;
            rightLeg = Part("Right Leg", PrimitiveType.Capsule,
                new Vector3(0.19f, -0.48f, 0f), new Vector3(0.19f, 0.53f, 0.21f), uniform).transform;
            Part("Left Boot", PrimitiveType.Sphere, new Vector3(-0.19f, -0.82f, 0.075f),
                new Vector3(0.23f, 0.13f, 0.34f), dark);
            Part("Right Boot", PrimitiveType.Sphere, new Vector3(0.19f, -0.82f, 0.075f),
                new Vector3(0.23f, 0.13f, 0.34f), dark);

            // Torso, vest and shoulder silhouette
            Part("Torso", PrimitiveType.Capsule, new Vector3(0f, 0.02f, 0f),
                new Vector3(0.62f, 0.57f, 0.34f), uniform);
            Part("Protective Vest", PrimitiveType.Capsule, new Vector3(0f, 0.04f, 0.185f),
                new Vector3(0.49f, 0.48f, 0.12f), vest);
            Part("Vest Collar", PrimitiveType.Sphere, new Vector3(0f, 0.30f, 0.02f),
                new Vector3(0.27f, 0.13f, 0.27f), dark);
            Part("Belt", PrimitiveType.Capsule, new Vector3(0f, -0.25f, 0.02f),
                new Vector3(0.49f, 0.09f, 0.29f), dark);
            Part("Back Pack", PrimitiveType.Capsule, new Vector3(0f, 0.05f, -0.22f),
                new Vector3(0.35f, 0.42f, 0.16f), dark);

            // Arms are separate pivots for simple walk-cycle animation.
            leftArm = Part("Left Arm", PrimitiveType.Capsule,
                new Vector3(-0.39f, 0.04f, 0f), new Vector3(0.18f, 0.48f, 0.19f), uniform).transform;
            rightArm = Part("Right Arm", PrimitiveType.Capsule,
                new Vector3(0.39f, 0.04f, 0f), new Vector3(0.18f, 0.48f, 0.19f), uniform).transform;
            Part("Left Glove", PrimitiveType.Sphere, new Vector3(-0.40f, -0.28f, 0.02f),
                new Vector3(0.16f, 0.14f, 0.16f), dark);
            Part("Right Glove", PrimitiveType.Sphere, new Vector3(0.40f, -0.28f, 0.02f),
                new Vector3(0.16f, 0.14f, 0.16f), dark);

            // Head, neck and helmet
            Part("Neck", PrimitiveType.Capsule, new Vector3(0f, 0.39f, 0f),
                new Vector3(0.17f, 0.16f, 0.17f), skin);
            Part("Head", PrimitiveType.Sphere, new Vector3(0f, 0.57f, 0.015f),
                new Vector3(0.34f, 0.39f, 0.32f), skin);
            Part("Helmet", PrimitiveType.Sphere, new Vector3(0f, 0.70f, -0.005f),
                new Vector3(0.39f, 0.25f, 0.37f), helmet);
            Part("Helmet Visor", PrimitiveType.Capsule, new Vector3(0f, 0.64f, 0.16f),
                new Vector3(0.30f, 0.045f, 0.12f), dark);
            Part("Shoulder Left", PrimitiveType.Sphere, new Vector3(-0.38f, 0.24f, 0f),
                new Vector3(0.23f, 0.19f, 0.23f), vest);
            Part("Shoulder Right", PrimitiveType.Sphere, new Vector3(0.38f, 0.24f, 0f),
                new Vector3(0.23f, 0.19f, 0.23f), vest);
        }

        private GameObject Part(string partName, PrimitiveType shape, Vector3 localPosition,
            Vector3 localScale, Color color)
        {
            GameObject part = GameObject.CreatePrimitive(shape);
            part.name = partName;
            part.transform.SetParent(transform, false);
            part.transform.localPosition = localPosition;
            part.transform.localScale = localScale;
            Collider collider = part.GetComponent<Collider>();
            if (collider != null) Destroy(collider);
            Renderer renderer = part.GetComponent<Renderer>();
            Material material = new Material(Shader.Find("Standard"));
            material.color = color;
            material.SetFloat("_Glossiness", 0.22f);
            renderer.material = material;
            return part;
        }

        private void LateUpdate()
        {
            Vector3 delta = transform.position - previousPosition;
            previousPosition = transform.position;
            float speed = delta.magnitude / Mathf.Max(Time.deltaTime, 0.0001f);
            float amount = Mathf.Clamp01(speed / 2.4f);
            animationClock += Time.deltaTime * Mathf.Lerp(1.8f, 8f, amount);
            float swing = Mathf.Sin(animationClock) * 28f * amount;
            if (leftArm != null) leftArm.localRotation = Quaternion.Euler(swing, 0f, -5f);
            if (rightArm != null) rightArm.localRotation = Quaternion.Euler(-swing, 0f, 5f);
            if (leftLeg != null) leftLeg.localRotation = Quaternion.Euler(-swing * 0.75f, 0f, 0f);
            if (rightLeg != null) rightLeg.localRotation = Quaternion.Euler(swing * 0.75f, 0f, 0f);
        }
    }
}