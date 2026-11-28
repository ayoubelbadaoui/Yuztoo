import '../../../../core/domain/core/result.dart';
import '../../domain/entities/client_gratification_config.dart';
import '../../domain/repositories/gratification_config_writer.dart';

class UpdateGratificationConfig {
  const UpdateGratificationConfig(this._repository);

  final GratificationConfigWriter _repository;

  Future<Result<void>> call({
    required String merchantId,
    required ClientGratificationConfig config,
  }) =>
      _repository.updateGratificationConfig(
        merchantId: merchantId,
        config: config,
      );
}
