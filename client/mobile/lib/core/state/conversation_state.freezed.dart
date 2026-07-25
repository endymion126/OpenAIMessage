// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'conversation_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$ConversationListState {
  List<Conversation> get conversations => throw _privateConstructorUsedError;
  bool get isLoading => throw _privateConstructorUsedError;
  bool get hasMore => throw _privateConstructorUsedError;
  String? get error => throw _privateConstructorUsedError;

  @JsonKey(ignore: true)
  $ConversationListStateCopyWith<ConversationListState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ConversationListStateCopyWith<$Res> {
  factory $ConversationListStateCopyWith(ConversationListState value,
          $Res Function(ConversationListState) then) =
      _$ConversationListStateCopyWithImpl<$Res, ConversationListState>;
  @useResult
  $Res call(
      {List<Conversation> conversations,
      bool isLoading,
      bool hasMore,
      String? error});
}

/// @nodoc
class _$ConversationListStateCopyWithImpl<$Res,
        $Val extends ConversationListState>
    implements $ConversationListStateCopyWith<$Res> {
  _$ConversationListStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? conversations = null,
    Object? isLoading = null,
    Object? hasMore = null,
    Object? error = freezed,
  }) {
    return _then(_value.copyWith(
      conversations: null == conversations
          ? _value.conversations
          : conversations // ignore: cast_nullable_to_non_nullable
              as List<Conversation>,
      isLoading: null == isLoading
          ? _value.isLoading
          : isLoading // ignore: cast_nullable_to_non_nullable
              as bool,
      hasMore: null == hasMore
          ? _value.hasMore
          : hasMore // ignore: cast_nullable_to_non_nullable
              as bool,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ConversationListStateImplCopyWith<$Res>
    implements $ConversationListStateCopyWith<$Res> {
  factory _$$ConversationListStateImplCopyWith(
          _$ConversationListStateImpl value,
          $Res Function(_$ConversationListStateImpl) then) =
      __$$ConversationListStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {List<Conversation> conversations,
      bool isLoading,
      bool hasMore,
      String? error});
}

/// @nodoc
class __$$ConversationListStateImplCopyWithImpl<$Res>
    extends _$ConversationListStateCopyWithImpl<$Res,
        _$ConversationListStateImpl>
    implements _$$ConversationListStateImplCopyWith<$Res> {
  __$$ConversationListStateImplCopyWithImpl(_$ConversationListStateImpl _value,
      $Res Function(_$ConversationListStateImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? conversations = null,
    Object? isLoading = null,
    Object? hasMore = null,
    Object? error = freezed,
  }) {
    return _then(_$ConversationListStateImpl(
      conversations: null == conversations
          ? _value._conversations
          : conversations // ignore: cast_nullable_to_non_nullable
              as List<Conversation>,
      isLoading: null == isLoading
          ? _value.isLoading
          : isLoading // ignore: cast_nullable_to_non_nullable
              as bool,
      hasMore: null == hasMore
          ? _value.hasMore
          : hasMore // ignore: cast_nullable_to_non_nullable
              as bool,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

class _$ConversationListStateImpl
    with DiagnosticableTreeMixin
    implements _ConversationListState {
  const _$ConversationListStateImpl(
      {final List<Conversation> conversations = const [],
      this.isLoading = false,
      this.hasMore = false,
      this.error})
      : _conversations = conversations;

  final List<Conversation> _conversations;
  @override
  @JsonKey()
  List<Conversation> get conversations {
    if (_conversations is EqualUnmodifiableListView) return _conversations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_conversations);
  }

  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool hasMore;
  @override
  final String? error;

  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) {
    return 'ConversationListState(conversations: $conversations, isLoading: $isLoading, hasMore: $hasMore, error: $error)';
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty('type', 'ConversationListState'))
      ..add(DiagnosticsProperty('conversations', conversations))
      ..add(DiagnosticsProperty('isLoading', isLoading))
      ..add(DiagnosticsProperty('hasMore', hasMore))
      ..add(DiagnosticsProperty('error', error));
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ConversationListStateImpl &&
            const DeepCollectionEquality()
                .equals(other._conversations, _conversations) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.error, error) || other.error == error));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_conversations),
      isLoading,
      hasMore,
      error);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ConversationListStateImplCopyWith<_$ConversationListStateImpl>
      get copyWith => __$$ConversationListStateImplCopyWithImpl<
          _$ConversationListStateImpl>(this, _$identity);
}

abstract class _ConversationListState implements ConversationListState {
  const factory _ConversationListState(
      {final List<Conversation> conversations,
      final bool isLoading,
      final bool hasMore,
      final String? error}) = _$ConversationListStateImpl;

  @override
  List<Conversation> get conversations;
  @override
  bool get isLoading;
  @override
  bool get hasMore;
  @override
  String? get error;
  @override
  @JsonKey(ignore: true)
  _$$ConversationListStateImplCopyWith<_$ConversationListStateImpl>
      get copyWith => throw _privateConstructorUsedError;
}
