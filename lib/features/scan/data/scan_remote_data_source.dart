import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/prediction.dart';

abstract class ScanPredictor {
  Future<PredictionResponse> predict(
    List<int> bytes, {
    bool useYolo = true,
    bool fallback = true,
    bool includeProbs = false,
    CancelToken? cancelToken,
  });
}

class ScanRemoteDataSource implements ScanPredictor {
  ScanRemoteDataSource(this._api);

  final ApiClient _api;

  @override
  Future<PredictionResponse> predict(
    List<int> bytes, {
    bool useYolo = true,
    bool fallback = true,
    bool includeProbs = false,
    CancelToken? cancelToken,
  }) async {
    if (!_api.isConfigured) throw ApiException.unconfigured;

    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: 'scan.jpg',
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });

    try {
      final res = await _api.dio.post<dynamic>(
        '/predict',
        data: form,
        queryParameters: {
          'use_yolo': useYolo,
          'fallback': fallback,
          'include_probs': includeProbs,
        },
        cancelToken: cancelToken,
      );
      final data = res.data;
      if (data is! Map<String, dynamic>) {
        throw const ApiException('Respons server tidak dikenali.');
      }
      return PredictionResponse.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
