import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/core/utils/app_snackbar.dart';
import 'package:trading_app_021/core/utils/currency_formatter.dart';
import 'package:trading_app_021/features/wallet/presentation/cubit/wallet_cubit.dart';

class _AddFundsState extends Equatable {
  const _AddFundsState({
    this.amountInput = '25000',
    this.presetVersion = 0,
    this.selectedBank = 'HDFC Bank •••• 4821 (UPI)',
    this.isSubmitting = false,
  });

  final String amountInput;
  final int presetVersion;
  final String selectedBank;
  final bool isSubmitting;

  _AddFundsState copyWith({
    String? amountInput,
    int? presetVersion,
    String? selectedBank,
    bool? isSubmitting,
  }) {
    return _AddFundsState(
      amountInput: amountInput ?? this.amountInput,
      presetVersion: presetVersion ?? this.presetVersion,
      selectedBank: selectedBank ?? this.selectedBank,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  List<Object?> get props => [
    amountInput,
    presetVersion,
    selectedBank,
    isSubmitting,
  ];
}

class _AddFundsCubit extends Cubit<_AddFundsState> {
  _AddFundsCubit() : super(const _AddFundsState());

  void updateAmount(String raw) => emit(state.copyWith(amountInput: raw));

  void selectPreset(String preset) => emit(
    state.copyWith(
      amountInput: preset,
      presetVersion: state.presetVersion + 1,
    ),
  );

  void selectBank(String bank) => emit(state.copyWith(selectedBank: bank));

  void setSubmitting(bool submitting) =>
      emit(state.copyWith(isSubmitting: submitting));
}

/// Upstox-style Add Funds modal bottom sheet.
class AddFundsBottomSheet extends StatelessWidget {
  const AddFundsBottomSheet({
    super.key,
    required this.currentBalancePaise,
    required this.parentContext,
  });

  final int currentBalancePaise;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<_AddFundsCubit>(
      create: (_) => _AddFundsCubit(),
      child: _AddFundsView(
        currentBalancePaise: currentBalancePaise,
        parentContext: parentContext,
      ),
    );
  }
}

class _AddFundsView extends StatelessWidget {
  const _AddFundsView({
    required this.currentBalancePaise,
    required this.parentContext,
  });

  final int currentBalancePaise;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.lg,
            AppDimensions.sm,
            AppDimensions.lg,
            AppDimensions.lg,
          ),
          child: BlocBuilder<_AddFundsCubit, _AddFundsState>(
            builder: (context, state) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    'Add Funds to Wallet',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Current Balance: ${CurrencyFormatter.formatInr(currentBalancePaise)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  TextFormField(
                    key: ValueKey('add_funds_preset_${state.presetVersion}'),
                    initialValue: state.amountInput,
                    enabled: !state.isSubmitting,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Amount (INR)',
                      prefixText: '₹ ',
                      prefixIcon: Icon(Icons.currency_rupee_rounded),
                    ),
                    onChanged: (v) =>
                        context.read<_AddFundsCubit>().updateAmount(v),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: AppDimensions.sm,
                    children: [
                      for (final preset in [
                        '10000',
                        '25000',
                        '50000',
                        '100000',
                      ])
                        ActionChip(
                          label: Text('+₹$preset'),
                          visualDensity: VisualDensity.compact,
                          onPressed: state.isSubmitting
                              ? null
                              : () => context
                                    .read<_AddFundsCubit>()
                                    .selectPreset(preset),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  RadioGroup<String>(
                    groupValue: state.selectedBank,
                    onChanged: (v) {
                      if (v != null) {
                        context.read<_AddFundsCubit>().selectBank(v);
                      }
                    },
                    child: const Card(
                      child: Column(
                        children: [
                          RadioListTile<String>(
                            value: 'HDFC Bank •••• 4821 (UPI)',
                            title: Text('HDFC Bank •••• 4821'),
                            subtitle: Text('Instant UPI Transfer (Free)'),
                          ),
                          Divider(),
                          RadioListTile<String>(
                            value: 'ICICI Bank •••• 9014 (NetBanking)',
                            title: Text('ICICI Bank •••• 9014'),
                            subtitle: Text('NetBanking'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: state.isSubmitting
                          ? null
                          : () => _submit(context, state),
                      child: const Text(
                        'Add Funds',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _submit(BuildContext context, _AddFundsState state) async {
    final rupees = int.tryParse(state.amountInput.trim());
    if (rupees == null || rupees <= 0 || rupees > 10000000) {
      AppSnackBar.show(
        context,
        'Enter an amount between ₹1 and ₹1,00,00,000',
        isError: true,
      );
      return;
    }

    final cubit = context.read<_AddFundsCubit>();
    cubit.setSubmitting(true);
    final amountPaise = rupees * 100;
    final res = await parentContext.read<WalletCubit>().addFunds(amountPaise);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
    if (parentContext.mounted) {
      res.when(
        success: (_) => AppSnackBar.show(
          parentContext,
          '${CurrencyFormatter.formatInr(amountPaise)} added via ${state.selectedBank}',
        ),
        failure: (f) =>
            AppSnackBar.show(parentContext, f.message, isError: true),
      );
    }
  }
}
