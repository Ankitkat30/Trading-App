import 'package:equatable/equatable.dart';

/// Immutable representation of a tradeable equity instrument in the stock master.
class Stock extends Equatable {
  const Stock({
    required this.id,
    required this.symbol,
    required this.companyName,
    required this.initialPricePaise,
    required this.sector,
  });

  final String id;
  final String symbol;
  final String companyName;
  final int initialPricePaise;
  final String sector;

  @override
  List<Object?> get props => [id, symbol, companyName, initialPricePaise, sector];
}

/// Centralized stock master containing the 10 NSE stocks used across the app.
abstract final class StockConstants {
  static const List<Stock> masterStocks = [
    Stock(
      id: 'STK_RELIANCE',
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries Ltd.',
      initialPricePaise: 294550, // ₹2,945.50
      sector: 'Energy & Retail',
    ),
    Stock(
      id: 'STK_TCS',
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services Ltd.',
      initialPricePaise: 389025, // ₹3,890.25
      sector: 'IT Services',
    ),
    Stock(
      id: 'STK_INFY',
      symbol: 'INFY',
      companyName: 'Infosys Ltd.',
      initialPricePaise: 156280, // ₹1,562.80
      sector: 'IT Services',
    ),
    Stock(
      id: 'STK_HDFCBANK',
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank Ltd.',
      initialPricePaise: 164840, // ₹1,648.40
      sector: 'Banking',
    ),
    Stock(
      id: 'STK_ICICIBANK',
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank Ltd.',
      initialPricePaise: 121560, // ₹1,215.60
      sector: 'Banking',
    ),
    Stock(
      id: 'STK_SBIN',
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      initialPricePaise: 78530, // ₹785.30
      sector: 'Banking',
    ),
    Stock(
      id: 'STK_ITC',
      symbol: 'ITC',
      companyName: 'ITC Ltd.',
      initialPricePaise: 47215, // ₹472.15
      sector: 'FMCG',
    ),
    Stock(
      id: 'STK_LT',
      symbol: 'LT',
      companyName: 'Larsen & Toubro Ltd.',
      initialPricePaise: 361290, // ₹3,612.90
      sector: 'Infrastructure',
    ),
    Stock(
      id: 'STK_BHARTIARTL',
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel Ltd.',
      initialPricePaise: 154075, // ₹1,540.75
      sector: 'Telecom',
    ),
    Stock(
      id: 'STK_AXISBANK',
      symbol: 'AXISBANK',
      companyName: 'Axis Bank Ltd.',
      initialPricePaise: 116845, // ₹1,168.45
      sector: 'Banking',
    ),
  ];

  static final Map<String, Stock> _bySymbol = {
    for (final stock in masterStocks) stock.symbol: stock,
  };

  /// Looks up a stock by its ticker symbol, or returns null if not found.
  static Stock? findBySymbol(String symbol) => _bySymbol[symbol.toUpperCase()];
}
