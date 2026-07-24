// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'friend_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$FriendListState {
  List<Friendship> get friends => throw _privateConstructorUsedError;
  List<FriendRequest> get requests => throw _privateConstructorUsedError;
  bool get isLoading => throw _privateConstructorUsedError;
  String? get error => throw _privateConstructorUsedError;

  @JsonKey(ignore: true)
  $FriendListStateCopyWith<FriendListState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FriendListStateCopyWith<$Res> {
  factory $FriendListStateCopyWith(
          FriendListState value, $Res Function(FriendListState) then) =
      _$FriendListStateCopyWithImpl<$Res, FriendListState>;
  @useResult
  $Res call(
      {List<Friendship> friends,
      List<FriendRequest> requests,
      bool isLoading,
      String? error});
}

/// @nodoc
class _$FriendListStateCopyWithImpl<$Res, $Val extends FriendListState>
    implements $FriendListStateCopyWith<$Res> {
  _$FriendListStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? friends = null,
    Object? requests = null,
    Object? isLoading = null,
    Object? error = freezed,
  }) {
    return _then(_value.copyWith(
      friends: null == friends
          ? _value.friends
          : friends // ignore: cast_nullable_to_non_nullable
              as List<Friendship>,
      requests: null == requests
          ? _value.requests
          : requests // ignore: cast_nullable_to_non_nullable
              as List<FriendRequest>,
      isLoading: null == isLoading
          ? _value.isLoading
          : isLoading // ignore: cast_nullable_to_non_nullable
              as bool,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$FriendListStateImplCopyWith<$Res>
    implements $FriendListStateCopyWith<$Res> {
  factory _$$FriendListStateImplCopyWith(_$FriendListStateImpl value,
          $Res Function(_$FriendListStateImpl) then) =
      __$$FriendListStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {List<Friendship> friends,
      List<FriendRequest> requests,
      bool isLoading,
      String? error});
}

/// @nodoc
class __$$FriendListStateImplCopyWithImpl<$Res>
    extends _$FriendListStateCopyWithImpl<$Res, _$FriendListStateImpl>
    implements _$$FriendListStateImplCopyWith<$Res> {
  __$$FriendListStateImplCopyWithImpl(
      _$FriendListStateImpl _value, $Res Function(_$FriendListStateImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? friends = null,
    Object? requests = null,
    Object? isLoading = null,
    Object? error = freezed,
  }) {
    return _then(_$FriendListStateImpl(
      friends: null == friends
          ? _value._friends
          : friends // ignore: cast_nullable_to_non_nullable
              as List<Friendship>,
      requests: null == requests
          ? _value._requests
          : requests // ignore: cast_nullable_to_non_nullable
              as List<FriendRequest>,
      isLoading: null == isLoading
          ? _value.isLoading
          : isLoading // ignore: cast_nullable_to_non_nullable
              as bool,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

class _$FriendListStateImpl
    with DiagnosticableTreeMixin
    implements _FriendListState {
  const _$FriendListStateImpl(
      {final List<Friendship> friends = const [],
      final List<FriendRequest> requests = const [],
      this.isLoading = false,
      this.error})
      : _friends = friends,
        _requests = requests;

  final List<Friendship> _friends;
  @override
  @JsonKey()
  List<Friendship> get friends {
    if (_friends is EqualUnmodifiableListView) return _friends;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_friends);
  }

  final List<FriendRequest> _requests;
  @override
  @JsonKey()
  List<FriendRequest> get requests {
    if (_requests is EqualUnmodifiableListView) return _requests;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_requests);
  }

  @override
  @JsonKey()
  final bool isLoading;
  @override
  final String? error;

  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) {
    return 'FriendListState(friends: $friends, requests: $requests, isLoading: $isLoading, error: $error)';
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('type', 'FriendListState'))
      ..add(DiagnosticsProperty('friends', friends))
      ..add(DiagnosticsProperty('requests', requests))
      ..add(DiagnosticsProperty('isLoading', isLoading))
      ..add(DiagnosticsProperty('error', error));
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FriendListStateImpl &&
            const DeepCollectionEquality().equals(other._friends, _friends) &&
            const DeepCollectionEquality().equals(other._requests, _requests) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.error, error) || other.error == error));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_friends),
      const DeepCollectionEquality().hash(_requests),
      isLoading,
      error);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$FriendListStateImplCopyWith<_$FriendListStateImpl> get copyWith =>
      __$$FriendListStateImplCopyWithImpl<_$FriendListStateImpl>(
          this, _$identity);
}

abstract class _FriendListState implements FriendListState {
  const factory _FriendListState(
      {final List<Friendship> friends,
      final List<FriendRequest> requests,
      final bool isLoading,
      final String? error}) = _$FriendListStateImpl;

  @override
  List<Friendship> get friends;
  @override
  List<FriendRequest> get requests;
  @override
  bool get isLoading;
  @override
  String? get error;
  @override
  @JsonKey(ignore: true)
  _$$FriendListStateImplCopyWith<_$FriendListStateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
