# TensorFlow Lite GPU 2.11.0 (ditarik oleh tflite_flutter 0.11.0) mereferensikan
# GpuDelegateFactory$Options yang tidak ikut terpaket. Aplikasi hanya memakai
# TFLite lewat FFI/C API, jadi kelas Java GPU delegate tersebut tidak dipanggil.
# Tanpa aturan ini, R8 menggagalkan build release Flutter.
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options
