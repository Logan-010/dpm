module Main (main) where

import Args qualified as AG
import System.Directory (createDirectoryIfMissing)
import System.Environment (getArgs, getEnv)
import System.FilePath (takeDirectory, (</>))
import System.IO (hPutStrLn, stderr)
import System.Info (os)
import Config (loadFrom)

main :: IO ()
main =
  getArgs >>= \args -> case AG.parse args of
    Left e -> hPutStrLn stderr $ "CLI parser error: " ++ e
    Right c
      | AG.help c -> hPutStrLn stderr AG.helpStr
      | AG.version c -> hPutStrLn stderr AG.versionStr
      | otherwise -> do
          cfgPath <- case AG.config c of
            Just p -> pure p
            Nothing ->
              getEnv (if os == "windows" then "USERPROFILE" else "HOME")
                >>= \d -> pure $ d </> ".dpmsrc" </> "config.json"
          createDirectoryIfMissing True (takeDirectory cfgPath)
          config <- loadFrom cfgPath

          print config

          pure ()
