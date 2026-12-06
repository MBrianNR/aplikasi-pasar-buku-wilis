import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/get_current_user_usecase.dart';
import '../../features/auth/domain/usecases/login_google_usecase.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../features/buku/data/datasources/buku_local_datasource.dart';
import '../../features/buku/data/datasources/buku_remote_datasource.dart';
import '../../features/buku/data/repositories/buku_repository_impl.dart';
import '../../features/buku/domain/repositories/buku_repository.dart';
import '../../features/buku/domain/usecases/create_buku_usecase.dart';
import '../../features/buku/domain/usecases/update_buku_usecase.dart';
import '../../features/buku/domain/usecases/delete_buku_usecase.dart';
import '../../features/buku/domain/usecases/get_buku_list_usecase.dart';
import '../../features/buku/domain/usecases/get_buku_temuan_usecase.dart';
import '../../features/buku/domain/usecases/get_kategori_ringkas_usecase.dart';
import '../../features/buku/domain/usecases/get_kategori_tematik_usecase.dart';
import '../../features/buku/presentation/viewmodels/koleksi_pribadi_viewmodel.dart';
import '../../features/buku/presentation/viewmodels/stok_kategori_viewmodel.dart';
import '../../features/chat/data/datasources/chat_local_datasource.dart';
import '../../features/chat/data/datasources/chat_remote_datasource.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/domain/usecases/get_pesan_chat_usecase.dart';
import '../../features/chat/domain/usecases/get_produk_chat_usecase.dart';
import '../../features/chat/domain/usecases/hapus_percakapan_usecase.dart';
import '../../features/chat/domain/usecases/kirim_pesan_usecase.dart';
import '../../features/chat/domain/usecases/terima_balasan_usecase.dart';
import '../../features/forum/data/datasources/forum_local_datasource.dart';
import '../../features/forum/data/datasources/forum_remote_datasource.dart';
import '../../features/forum/data/repositories/forum_repository_impl.dart';
import '../../features/forum/domain/repositories/forum_repository.dart';
import '../../features/forum/domain/usecases/create_post_usecase.dart';
import '../../features/forum/domain/usecases/get_posts_usecase.dart';
import '../../features/forum/domain/usecases/toggle_like_usecase.dart';
import '../../features/forum/presentation/viewmodels/forum_viewmodel.dart';
import '../../features/kios/data/datasources/kios_local_datasource.dart';
import '../../features/kios/data/datasources/kios_remote_datasource.dart';
import '../../features/kios/data/repositories/kios_repository_impl.dart';
import '../../features/kios/domain/repositories/kios_repository.dart';
import '../../features/kios/domain/usecases/get_buku_populer_usecase.dart';
import '../../features/kios/domain/usecases/get_daftar_kios_usecase.dart';
import '../../features/kios/domain/usecases/get_fasilitas_usecase.dart';
import '../../features/kios/presentation/viewmodels/denah_viewmodel.dart';
import '../../features/tentang/data/datasources/tentang_local_datasource.dart';
import '../../features/tentang/data/repositories/tentang_repository_impl.dart';
import '../../features/tentang/domain/repositories/tentang_repository.dart';

class Injection {
  Injection._();

  static final Map<Type, dynamic> _instances = {};
  static final Map<Type, dynamic Function()> _factories = {};

  static void registerSingleton<T>(T instance) {
    _instances[T] = instance;
  }

  static void registerFactory<T>(T Function() factory) {
    _factories[T] = factory;
  }

  static T get<T>() {
    if (_instances.containsKey(T)) {
      return _instances[T] as T;
    }
    if (_factories.containsKey(T)) {
      return _factories[T]!() as T;
    }
    throw Exception('Object of type $T is not registered in Injection container.');
  }

  static T? tryGet<T>() {
    if (_instances.containsKey(T)) return _instances[T] as T;
    if (_factories.containsKey(T)) return _factories[T]!() as T;
    return null;
  }

  static void init() {
    // ----------------- DATA SOURCES -----------------
    final authRemoteDataSource = AuthRemoteDataSourceImpl();
    registerSingleton<AuthRemoteDataSource>(authRemoteDataSource);

    final bukuRemoteDataSource = BukuRemoteDataSourceImpl(auth: authRemoteDataSource);
    registerSingleton<BukuRemoteDataSource>(bukuRemoteDataSource);

    final bukuLocalDataSource = BukuLocalDataSourceImpl();
    registerSingleton<BukuLocalDataSource>(bukuLocalDataSource);

    final kiosLocalDataSource = KiosLocalDataSourceImpl();
    registerSingleton<KiosLocalDataSource>(kiosLocalDataSource);

    final kiosRemoteDataSource = KiosRemoteDataSourceImpl(
      apiBaseUrl: authRemoteDataSource.baseUrl,
    );
    registerSingleton<KiosRemoteDataSource>(kiosRemoteDataSource);

    final forumLocalDataSource = ForumLocalDataSourceImpl();
    registerSingleton<ForumLocalDataSource>(forumLocalDataSource);
    final forumRemoteDataSource = ForumRemoteDataSource(authRemoteDataSource);
    registerSingleton<ForumRemoteDataSource>(forumRemoteDataSource);

    final tentangLocalDataSource = TentangLocalDataSourceImpl();
    registerSingleton<TentangLocalDataSource>(tentangLocalDataSource);

    final chatLocalDataSource = ChatLocalDataSourceImpl();
    registerSingleton<ChatLocalDataSource>(chatLocalDataSource);
    registerSingleton<ChatRemoteDataSource>(ChatRemoteDataSource(authRemoteDataSource));

    // ----------------- REPOSITORIES -----------------
    final authRepository = AuthRepositoryImpl(authRemoteDataSource);
    registerSingleton<AuthRepository>(authRepository);

    final bukuRepository = BukuRepositoryImpl(
      remoteDataSource: bukuRemoteDataSource,
      localDataSource: bukuLocalDataSource,
    );
    registerSingleton<BukuRepository>(bukuRepository);

    final kiosRepository = KiosRepositoryImpl(kiosLocalDataSource, kiosRemoteDataSource);
    registerSingleton<KiosRepository>(kiosRepository);

    final forumRepository = ForumRepositoryImpl(forumLocalDataSource, forumRemoteDataSource);
    registerSingleton<ForumRepository>(forumRepository);

    final tentangRepository = TentangRepositoryImpl(tentangLocalDataSource);
    registerSingleton<TentangRepository>(tentangRepository);

    final chatRepository = ChatRepositoryImpl(chatLocalDataSource);
    registerSingleton<ChatRepository>(chatRepository);

    // ----------------- USE CASES -----------------
    // Auth
    final loginUseCase = LoginUseCase(authRepository);
    final loginGoogleUseCase = LoginGoogleUseCase(authRepository);
    final registerUseCase = RegisterUseCase(authRepository);
    final logoutUseCase = LogoutUseCase(authRepository);
    final getCurrentUserUseCase = GetCurrentUserUseCase(authRepository);
    registerSingleton<LoginUseCase>(loginUseCase);
    registerSingleton<LoginGoogleUseCase>(loginGoogleUseCase);
    registerSingleton<RegisterUseCase>(registerUseCase);
    registerSingleton<LogoutUseCase>(logoutUseCase);
    registerSingleton<GetCurrentUserUseCase>(getCurrentUserUseCase);

    // Buku
    final getBukuListUseCase = GetBukuListUseCase(bukuRepository);
    final createBukuUseCase = CreateBukuUseCase(bukuRepository);
    final updateBukuUseCase = UpdateBukuUseCase(bukuRepository);
    final deleteBukuUseCase = DeleteBukuUseCase(bukuRepository);
    final getKategoriRingkasUseCase = GetKategoriRingkasUseCase(bukuRepository);
    final getKategoriTematikUseCase = GetKategoriTematikUseCase(bukuRepository);
    final getBukuTemuanUseCase = GetBukuTemuanUseCase(bukuRepository);
    registerSingleton<GetBukuListUseCase>(getBukuListUseCase);
    registerSingleton<CreateBukuUseCase>(createBukuUseCase);
    registerSingleton<UpdateBukuUseCase>(updateBukuUseCase);
    registerSingleton<DeleteBukuUseCase>(deleteBukuUseCase);
    registerSingleton<GetKategoriRingkasUseCase>(getKategoriRingkasUseCase);
    registerSingleton<GetKategoriTematikUseCase>(getKategoriTematikUseCase);
    registerSingleton<GetBukuTemuanUseCase>(getBukuTemuanUseCase);

    // Kios
    final getDaftarKiosUseCase = GetDaftarKiosUseCase(kiosRepository);
    final getBukuPopulerUseCase = GetBukuPopulerUseCase(kiosRepository);
    final getFasilitasPublikUseCase = GetFasilitasPublikUseCase(kiosRepository);
    registerSingleton<GetDaftarKiosUseCase>(getDaftarKiosUseCase);
    registerSingleton<GetBukuPopulerUseCase>(getBukuPopulerUseCase);
    registerSingleton<GetFasilitasPublikUseCase>(getFasilitasPublikUseCase);

    // Forum
    final getPostsUseCase = GetPostsUseCase(forumRepository);
    final createPostUseCase = CreatePostUseCase(forumRepository);
    final toggleLikeUseCase = ToggleLikeUseCase(forumRepository);
    registerSingleton<GetPostsUseCase>(getPostsUseCase);
    registerSingleton<CreatePostUseCase>(createPostUseCase);
    registerSingleton<ToggleLikeUseCase>(toggleLikeUseCase);

    // Tentang
    final getFaqUseCase = GetFaqUseCase(tentangRepository);
    final getFasilitasPengunjungUseCase = GetFasilitasPengunjungUseCase(tentangRepository);
    registerSingleton<GetFaqUseCase>(getFaqUseCase);
    registerSingleton<GetFasilitasPengunjungUseCase>(getFasilitasPengunjungUseCase);

    // Chat (ViewModel dibuat per halaman chat, satu per kios)
    registerSingleton<GetPesanChatUseCase>(GetPesanChatUseCase(chatRepository));
    registerSingleton<GetProdukChatUseCase>(GetProdukChatUseCase(chatRepository));
    registerSingleton<KirimPesanUseCase>(KirimPesanUseCase(chatRepository));
    registerSingleton<TerimaBalasanUseCase>(TerimaBalasanUseCase(chatRepository));
    registerSingleton<HapusPercakapanUseCase>(HapusPercakapanUseCase(chatRepository));

    // ----------------- VIEW MODELS -----------------
    final authViewModel = AuthViewModel(
      loginUseCase: loginUseCase,
      registerUseCase: registerUseCase,
      logoutUseCase: logoutUseCase,
      getCurrentUserUseCase: getCurrentUserUseCase,
      loginGoogleUseCase: loginGoogleUseCase,
    );
    registerSingleton<AuthViewModel>(authViewModel);

    final koleksiPribadiViewModel = KoleksiPribadiViewModel()..init();
    registerSingleton<KoleksiPribadiViewModel>(koleksiPribadiViewModel);

    final stokKategoriViewModel = StokKategoriViewModel(
      getBukuListUseCase: getBukuListUseCase,
    );
    registerSingleton<StokKategoriViewModel>(stokKategoriViewModel);

    final denahViewModel = DenahViewModel(
      getDaftarKiosUseCase: getDaftarKiosUseCase,
      getBukuListUseCase: getBukuListUseCase,
      getFasilitasPublikUseCase: getFasilitasPublikUseCase,
      koleksiPribadi: koleksiPribadiViewModel,
    );
    registerSingleton<DenahViewModel>(denahViewModel);

    final forumViewModel = ForumViewModel(repository: forumRepository);
    registerSingleton<ForumViewModel>(forumViewModel);
  }
}
