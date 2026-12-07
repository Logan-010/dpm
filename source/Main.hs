module Main (main) where

import Args qualified as AG
import Config (Config (..), loadFrom)
import Data.DPM.Database (load)
import System.Directory (createDirectoryIfMissing)
import System.Environment (getArgs, getEnv)
import System.FilePath (takeDirectory, (</>))
import System.IO (hPutStrLn, stderr)
import System.Info (os)
import Network.HTTP.Serve (run)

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
          createDirectoryIfMissing True $ packageDir config
          index <- load $ packageDir config

          mtls <-
                if https config
                  then case (cert config, key config) of
                    (Just ce, Just k) -> pure $ Just (ce, k)
                    _ -> fail "HTTPS requires a cert and a key."
                  else
                    pure Nothing

          run (host config, port config) mtls (packageDir config) index (subsources config)
