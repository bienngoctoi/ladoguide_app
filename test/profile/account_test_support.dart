import 'package:dio/dio.dart';
import 'package:ladoguide_app/di/injection.dart';
import 'package:ladoguide_app/features/profile/data/datasources/account_remote_data_source.dart';
import 'package:ladoguide_app/features/profile/data/repositories/account_repository_impl.dart';
import 'package:ladoguide_app/features/profile/domain/repositories/account_repository.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_action_bloc.dart';
import 'package:ladoguide_app/features/profile/presentation/bloc/profile_collection_bloc.dart';

void registerAccountDependencies(Dio dio) {
  sl.registerSingleton<AccountRepository>(
    AccountRepositoryImpl(AccountRemoteDataSource(dio)),
  );
  sl.registerFactory(() => ProfileActionBloc(sl<AccountRepository>()));
  sl.registerFactory(() => ProfileCollectionBloc(sl<AccountRepository>()));
}
