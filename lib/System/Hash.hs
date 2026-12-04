{-# LANGUAGE DataKinds #-}

module System.Hash (hash, decodeHex, encodeHex) where

import qualified BLAKE3 as B3
import qualified Data.ByteArray as BA
import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import Data.Char (digitToInt, intToDigit, isHexDigit)
import GHC.IO.IOMode (IOMode (ReadMode))
import System.IO (withBinaryFile)

decodeHex :: String -> Maybe ByteString
decodeHex = fmap BS.pack . go
  where
    go [] = Just []
    go (a : b : rest)
      | isHexDigit a && isHexDigit b =
          (fromIntegral (digitToInt a * 16 + digitToInt b) :)
            <$> go rest
    go _ = Nothing

encodeHex :: ByteString -> String
encodeHex = concatMap encodeByte . BS.unpack
  where
    encodeByte b =
      [ intToDigit (fromIntegral b `div` 16),
        intToDigit (fromIntegral b `mod` 16)
      ]

hash :: FilePath -> IO ByteString
hash path = withBinaryFile path ReadMode $ \f ->
  let go hsh = do
        BS.hGet f chunkSize >>= \b ->
          if BS.null b
            then pure $ B3.finalize hsh
            else go $! B3.update hsh [b]
   in go (B3.init Nothing) >>= \hs ->
        pure $ BA.convert (hs :: B3.Digest 32)
  where
    chunkSize = 32 * 1024
