{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE ScopedTypeVariables #-}

module Data.DPM.Archive (extract, readManifest, readSignature, readPublicKey) where

import Codec.Archive.Zip (unpackInto, withArchive)
import Control.Exception (throw)
import Control.Monad (unless)
import Crypto.DPM (encodeHex, hash)
import Crypto.Sign.Ed25519 (PublicKey (PublicKey), Signature (Signature))
import Data.Aeson (decode)
import Data.ByteString (ByteString)
import Data.ByteString qualified as BS
import Data.ByteString.Lazy qualified as LBS
import Data.DPM.Manifest (Manifest)
import Data.List (isSuffixOf)
import System.Directory (XdgDirectory (XdgCache), createDirectoryIfMissing, getXdgDirectory)
import System.FilePath ((</>))
import System.IO.Error (isDoesNotExistError, tryIOError)

getCacheDir :: String -> String -> IO FilePath
getCacheDir appName dirName = do
  base <- getXdgDirectory XdgCache appName
  let path = base </> dirName
  createDirectoryIfMissing True path
  pure path

extract :: FilePath -> IO (ByteString, FilePath)
extract path = do
  unless (".dpm" `isSuffixOf` path) $ fail "File is not a DPM archive"
  hsh <- hash path
  to <- getCacheDir "dpm" $ encodeHex hsh
  withArchive path (unpackInto to)
  pure (hsh, to)

readManifest :: FilePath -> IO (Maybe Manifest)
readManifest base =
  tryIOError (LBS.readFile $ base </> "manifest.json")
    >>= \case
      Left err
        | isDoesNotExistError err -> pure Nothing
        | otherwise -> throw err
      Right c -> pure $ decode c

readPublicKey :: FilePath -> IO (Maybe PublicKey)
readPublicKey base =
  tryIOError (BS.readFile $ base </> "key.bin")
    >>= \case
      Left err
        | isDoesNotExistError err -> pure Nothing
        | otherwise -> throw err
      Right c -> pure $ Just $ PublicKey c

readSignature :: FilePath -> IO (Maybe Signature)
readSignature base =
  tryIOError (BS.readFile $ base </> "signature.bin")
    >>= \case
      Left err
        | isDoesNotExistError err -> pure Nothing
        | otherwise -> throw err
      Right c -> pure $ Just $ Signature c
