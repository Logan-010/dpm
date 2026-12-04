{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE ScopedTypeVariables #-}

module Data.DPM.Archive (extract, readManifest) where

import Codec.Archive.Zip (unpackInto, withArchive)
import Control.Exception (throw)
import Control.Monad (unless)
import Data.Aeson (decode)
import qualified Data.ByteString.Lazy as BS
import Data.DPM.Manifest (Manifest)
import Data.List (isSuffixOf)
import System.Directory (XdgDirectory (XdgCache), createDirectoryIfMissing, getXdgDirectory)
import System.FilePath ((</>))
import System.Hash (encodeHex, hash)
import System.IO.Error (isDoesNotExistError, tryIOError)

getCacheDir :: String -> String -> IO FilePath
getCacheDir appName dirName = do
  base <- getXdgDirectory XdgCache appName
  let path = base </> dirName
  createDirectoryIfMissing True path
  pure path

extract :: FilePath -> IO FilePath
extract path = do
  unless (".dpm" `isSuffixOf` path) $ fail "File is not a DPM archive"
  hsh <- hash path
  to <- getCacheDir "dpm" $ encodeHex hsh
  withArchive path (unpackInto to)
  pure to

readManifest :: FilePath -> IO (Maybe Manifest)
readManifest base =
  tryIOError (BS.readFile $ base </> "manifest.json")
    >>= \case
      Left err
        | isDoesNotExistError err -> pure Nothing
        | otherwise -> throw err
      Right c -> pure $ decode c
