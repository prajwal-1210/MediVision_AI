from fastapi import APIRouter, File, UploadFile, Form, HTTPException
import numpy as np
import cv2
import joblib
import pandas as pd
from io import BytesIO
import base64
from PIL import Image

import tensorflow as tf
from tensorflow.keras.models import Model
from tensorflow.keras.layers import Input, Dense, GlobalAveragePooling2D, Dropout, Concatenate
from tensorflow.keras.applications import EfficientNetB3
import traceback # For detailed error printing

router = APIRouter()

# --- Configuration ---
IMG_SIZE = 300
MODEL_PATH = "saved_models/multimodal_skin_model_final_v3.h5"
CLASSES_PATH = "saved_models/label_classes.pkl"
PREPROCESSOR_PATH = "saved_models/metadata_preprocessor.pkl"

# --- NEW: Explanations Dictionary ---
DISEASE_EXPLANATIONS = {
    'nv': "The model focused on features typical of a Melanocytic Nevus (mole). The heatmap highlights symmetrical patterns and uniform coloration.",
    'mel': "The model identified areas consistent with Melanoma, often indicated by asymmetry, irregular borders, varied coloration, or specific structures highlighted in the heatmap.",
    'bkl': "Features consistent with Benign Keratosis (like a 'stuck-on' appearance or waxy texture) were highlighted by the model.",
    'bcc': "The highlighted regions suggest features common in Basal Cell Carcinoma, such as pearly appearance or telangiectasias (small blood vessels).",
    'akiec': "Areas indicate potential Actinic Keratosis, often related to sun exposure, showing focus on rough or scaly patches.",
    'vasc': "The model focused on patterns suggestive of a Vascular Lesion, highlighting blood vessel structures or reddish/purplish coloration.",
    'df': "Features consistent with Dermatofibroma (like a central dimple or firm nodule appearance) were identified in the highlighted zone.",
    'unknown': "The model's focus areas are unclear or inconclusive based on the prediction. Consult a specialist."
}
# --- END NEW ---

# --- Grad-CAM Utilities (Convert inputs to Tensors) ---
def make_gradcam_heatmap(img_array, model, last_conv_layer_name, pred_index=None):
    """ Generates Grad-CAM heatmap using GradientTape directly on the main model. """
    try:
        # Define a temporary model
        try:
            last_conv_layer = model.get_layer(last_conv_layer_name)
        except ValueError:
            base_model_layer = model.get_layer('efficientnetb3_base')
            last_conv_layer = base_model_layer.get_layer(last_conv_layer_name)

        temp_model = tf.keras.models.Model(
            model.inputs,
            [last_conv_layer.output, model.output]
        )
    except Exception as e:
        print(f"ERROR: Failed to create temp_model for Grad-CAM. Layer='{last_conv_layer_name}'. {e}")
        traceback.print_exc()
        raise ValueError(f"Grad-CAM temp model setup failed.")

    # Get metadata shape and create dummy tensor
    try:
        meta_input_dim = meta_preprocessor.transform(
             pd.DataFrame([[30, 'male', 'scalp']], columns=['age', 'sex', 'localization'])
        ).shape[1]
        dummy_meta_input = tf.zeros((1, meta_input_dim))
    except Exception as e:
        print(f"ERROR: Could not determine metadata input shape from preprocessor. {e}")
        traceback.print_exc()
        raise ValueError("Failed to create dummy metadata for Grad-CAM.")

    # Convert NumPy image array to Tensor
    img_tensor = tf.convert_to_tensor(img_array, dtype=tf.float32)

    with tf.GradientTape() as tape:
        # Run the temp_model
        conv_outputs_inside_tape, preds_inside_tape = temp_model([img_tensor, dummy_meta_input])
        tape.watch(conv_outputs_inside_tape)

        if pred_index is None:
            pred_index = tf.argmax(preds_inside_tape[0])
        class_channel = preds_inside_tape[:, pred_index]

    # Calculate gradients
    grads = tape.gradient(class_channel, conv_outputs_inside_tape)
    if grads is None:
        raise ValueError("Gradient calculation returned None.")

    # Compute heatmap
    pooled_grads = tf.reduce_mean(grads, axis=(0, 1, 2))
    conv_outputs = conv_outputs_inside_tape[0]
    heatmap = conv_outputs @ pooled_grads[..., tf.newaxis]
    heatmap = tf.squeeze(heatmap)
    heatmap = tf.maximum(heatmap, 0) / (tf.math.reduce_max(heatmap) + 1e-9)
    return heatmap.numpy()

# --- get_gradcam_overlay_base64 (No changes needed) ---
def get_gradcam_overlay_base64(original_img_resized, heatmap):
    heatmap = cv2.resize(heatmap, (original_img_resized.shape[1], original_img_resized.shape[0]))
    heatmap = np.uint8(255 * heatmap)
    heatmap = cv2.applyColorMap(heatmap, cv2.COLORMAP_JET)
    original_img_uint8 = np.uint8(original_img_resized)
    superimposed_img = cv2.addWeighted(original_img_uint8, 0.6, heatmap, 0.4, 0)
    pil_img = Image.fromarray(cv2.cvtColor(superimposed_img, cv2.COLOR_BGR2RGB))
    buff = BytesIO()
    pil_img.save(buff, format="JPEG")
    base64_string = base64.b64encode(buff.getvalue()).decode("utf-8")
    return base64_string

# --- Model Building Function (No changes needed) ---
def build_model(meta_features_shape, num_classes):
    img_input = Input(shape=(IMG_SIZE, IMG_SIZE, 3), name='image_input')
    base_model = EfficientNetB3(weights=None, include_top=False, input_tensor=img_input, name='efficientnetb3_base')
    base_model.trainable = False
    cnn_branch = base_model.output
    cnn_branch = GlobalAveragePooling2D()(cnn_branch)
    cnn_branch = Dense(256, activation='relu')(cnn_branch)
    cnn_branch = Dropout(0.5)(cnn_branch)
    meta_input = Input(shape=(meta_features_shape,), name='metadata_input')
    ann_branch = Dense(32, activation='relu')(meta_input)
    ann_branch = Dropout(0.3)(ann_branch)
    combined = Concatenate()([cnn_branch, ann_branch])
    combined = Dense(128, activation='relu')(combined)
    combined = Dropout(0.5)(combined)
    final_output = Dense(num_classes, activation='softmax', name='output')(combined)
    model = Model(inputs=[img_input, meta_input], outputs=final_output)
    return model, base_model

# --- Load Models / Preprocessors / Find Layer (No changes needed) ---
model = None
LAST_CONV_LAYER_NAME = None
class_names = None
meta_preprocessor = None # Keep this global

try:
    class_names = joblib.load(CLASSES_PATH)
    meta_preprocessor = joblib.load(PREPROCESSOR_PATH) # Load globally
    dummy_meta = pd.DataFrame([[30, 'male', 'scalp']], columns=['age', 'sex', 'localization'])
    meta_feature_count = meta_preprocessor.transform(dummy_meta).shape[1]
    num_classes = len(class_names)
    model, base_model_ref = build_model(meta_feature_count, num_classes)
    model.load_weights(MODEL_PATH)
    print(f"✅ Main model weights loaded successfully.")
    for layer in reversed(base_model_ref.layers):
        if isinstance(layer, (tf.keras.layers.Conv2D, tf.keras.layers.DepthwiseConv2D)):
            LAST_CONV_LAYER_NAME = layer.name
            break
    if LAST_CONV_LAYER_NAME:
         print(f"✅ Last convolutional layer for Grad-CAM: {LAST_CONV_LAYER_NAME}")
    else:
         print("⚠️ Could not find conv layer name, explainability disabled.")
except Exception as e:
    print(f"❌ Error during model setup: {e}")
    traceback.print_exc()
    model = None
    LAST_CONV_LAYER_NAME = None
    class_names = None
    meta_preprocessor = None # Ensure it's None on error

# --- API Endpoint ---
@router.post("/diagnose/skin")
async def diagnose_skin(
    file: UploadFile = File(...),
    age: int = Form(...),
    sex: str = Form(...),
    localization: str = Form(...)
):
    if not model:
        raise HTTPException(status_code=500, detail="Main model failed to load.")
    if not meta_preprocessor: # Add check for preprocessor
        raise HTTPException(status_code=500, detail="Metadata preprocessor failed to load.")

    # --- 1. Process Image ---
    contents = await file.read()
    np_img = np.frombuffer(contents, np.uint8)
    img = cv2.imdecode(np_img, cv2.IMREAD_COLOR)
    if img is None: raise HTTPException(status_code=400, detail="Invalid image file.")
    img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    img_resized = cv2.resize(img_rgb, (IMG_SIZE, IMG_SIZE))
    img_array_batch = np.expand_dims(img_resized, axis=0)

    # --- 2. Process Metadata ---
    try:
        meta_df = pd.DataFrame([[age, sex, localization]], columns=['age', 'sex', 'localization'])
        meta_array = meta_preprocessor.transform(meta_df)
    except Exception as e:
        print(f"Error processing metadata: {e}")
        traceback.print_exc()
        raise HTTPException(status_code=400, detail=f"Invalid metadata: {e}")

    # --- 3. Make Prediction ---
    try:
        preds = model.predict([img_array_batch, meta_array])
        class_idx = int(np.argmax(preds))
        confidence = float(np.max(preds))
        predicted_class = class_names[class_idx]
    except Exception as e:
        print(f"Error during prediction: {e}")
        traceback.print_exc()
        raise HTTPException(status_code=500, detail="Model prediction failed.")

    # --- 4. Generate Grad-CAM ---
    grad_cam_base64 = "N/A - Explainability disabled"
    if LAST_CONV_LAYER_NAME:
        try:
            img_array_normalized = img_array_batch / 255.0
            heatmap = make_gradcam_heatmap(img_array_normalized, model, LAST_CONV_LAYER_NAME, pred_index=class_idx)
            grad_cam_base64 = get_gradcam_overlay_base64(img_resized, heatmap)
            print("✅ Grad-CAM generated successfully.")
        except Exception as e:
            print(f"⚠️ Error generating Grad-CAM: {e}")
            traceback.print_exc()
            grad_cam_base64 = "Error generating Grad-CAM"
    else:
        print("⚠️ Skipping Grad-CAM generation as conv layer wasn't found.")

    # --- 5. Get Explanation Text ---
    explanation = DISEASE_EXPLANATIONS.get(predicted_class, DISEASE_EXPLANATIONS['unknown'])

    # --- Return final result ---
    return {
        "disease": predicted_class,
        "confidence": round(confidence * 100, 2),
        "grad_cam_image": grad_cam_base64,
        "explanation_text": explanation # <-- ADDED EXPLANATION
    }