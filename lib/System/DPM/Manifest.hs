{-# LANGUAGE DataKinds #-}

module System.DPM.Manifest (validate) where

import qualified BLAKE3 as B3
import Control.Monad (unless)
import qualified Data.ByteArray as BA
import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import Data.DPM.Manifest (Manifest)
import qualified Data.DPM.Manifest as MN
import Data.Foldable (forM_)
import qualified Data.Map as Map
import System.FilePath ((</>))
import System.IO (IOMode (ReadMode), withBinaryFile)
import System.Info (arch, os)

chunkSize :: Int
chunkSize = 32 * 1024

checkHash :: FilePath -> ByteString -> IO ()
checkHash path expected = withBinaryFile path ReadMode $ \f ->
  let go hsh = do
        BS.hGet f chunkSize >>= \b ->
          if BS.null b
            then pure $ B3.finalize hsh
            else go $! B3.update hsh [b]
   in do
        go (B3.init Nothing) >>= \hash ->
          unless (BA.convert (hash :: B3.Digest 32) == expected) $
            fail "Invalid hash"

validate :: FilePath -> Manifest -> IO ()
validate base manifest = do
  unless (MN.os manifest == os && MN.arch manifest == arch) $
    fail $
      "Unsupported OS/Arch pair, expected (" ++ os ++ ", " ++ arch ++ "), got (" ++ MN.os manifest ++ ", " ++ MN.arch manifest ++ ")."
  forM_ (Map.toList $ MN.executable manifest) $ \(k, v) ->
    checkHash (base </> k) $ MN.innerHash v
  forM_ (Map.toList $ MN.library manifest) $ \(k, v) ->
    checkHash (base </> k) $ MN.innerHash v
  forM_ (Map.toList $ MN.resource manifest) $ \(k, v) ->
    checkHash (base </> k) $ MN.innerHash $ MN.hash v
  forM_ (Map.toList $ MN.configuration manifest) $ \(k, v) ->
    checkHash (base </> k) $ MN.innerHash $ MN.hash v
