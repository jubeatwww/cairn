-- orderbook_futures_of(symbol = 'FITXN*1.TF'): orderbook_futures (17-orderbook_futures.sql) for one
-- symbol, for a reader that wants one symbol's books over a time range (hindsight). As
-- tick_futures_of (20-tick_futures_of.sql) is to tick_futures: the symbol is a parameter, mapped
-- back to Shioaji's name before it reaches market_quotes' primary key, and the outer WHERE reads
-- the renamed one. The subquery keeps the name market_quotes for the columns read as
-- market_quotes.bid1 / .ask1 (bid1 and ask1 are also aliases here). The rest is orderbook_futures':
-- keep the two the same.
CREATE OR REPLACE VIEW orderbook_futures_of AS
SELECT
    ts, symbol,
    bid1, bid2, bid3, bid4, bid5, bid1_vol, bid2_vol, bid3_vol, bid4_vol, bid5_vol,
    ask1, ask2, ask3, ask4, ask5, ask1_vol, ask2_vol, ask3_vol, ask4_vol, ask5_vol,
    open_interest, oi_change, settlement_price, prev_close, open_price, high_price, low_price,
    mark_bias, bid_order_count, bid_order_size, ask_order_count, ask_order_size,
    buy_match_qty, sell_match_qty
FROM orderbook_futures_mdj
WHERE symbol = {symbol:String} AND ts < toDateTime64('2026-10-21 22:00:00', 3, 'UTC')
UNION ALL
SELECT
    CAST(ts AS DateTime64(3)) AS ts,
    transform(symbol, ['TXF', 'MXF', 'TMF'], ['FITXN*1.TF', 'FIMTXN*1.TF', 'FITMN*1.TF'], symbol) AS symbol,
    toUInt32(round(if(market_quotes.bid1 = 999999999, 0, market_quotes.bid1) * 100)) AS bid1, toUInt32(round(bid2 * 100)) AS bid2,
    toUInt32(round(bid3 * 100)) AS bid3, toUInt32(round(bid4 * 100)) AS bid4,
    toUInt32(round(bid5 * 100)) AS bid5,
    if(market_quotes.bid1 = 999999999, 0, bid1_qty) AS bid1_vol, bid2_qty AS bid2_vol, bid3_qty AS bid3_vol, bid4_qty AS bid4_vol, bid5_qty AS bid5_vol,
    toUInt32(round(if(market_quotes.ask1 = -999999999, 0, market_quotes.ask1) * 100)) AS ask1, toUInt32(round(ask2 * 100)) AS ask2,
    toUInt32(round(ask3 * 100)) AS ask3, toUInt32(round(ask4 * 100)) AS ask4,
    toUInt32(round(ask5 * 100)) AS ask5,
    if(market_quotes.ask1 = -999999999, 0, ask1_qty) AS ask1_vol, ask2_qty AS ask2_vol, ask3_qty AS ask3_vol, ask4_qty AS ask4_vol, ask5_qty AS ask5_vol,
    toUInt32(0) AS open_interest, toInt32(0) AS oi_change, toUInt32(0) AS settlement_price,
    toUInt32(0) AS prev_close, toUInt32(0) AS open_price, toUInt32(0) AS high_price,
    toUInt32(0) AS low_price, toInt32(0) AS mark_bias,
    toUInt32(0) AS bid_order_count, toUInt32(0) AS bid_order_size,
    toUInt32(0) AS ask_order_count, toUInt32(0) AS ask_order_size,
    toUInt32(0) AS buy_match_qty, toUInt32(0) AS sell_match_qty
FROM
(
    SELECT *
    FROM market_quotes
    WHERE symbol = multiIf({symbol:String} = 'FITXN*1.TF', 'TXF', {symbol:String} = 'FIMTXN*1.TF', 'MXF',
                           {symbol:String} = 'FITMN*1.TF', 'TMF', {symbol:String})
      AND asset = 'futures' AND source = 'sinopac'
      AND ts >= toDateTime64('2026-10-21 22:00:00', 6, 'UTC')
) AS market_quotes
WHERE symbol = {symbol:String}
