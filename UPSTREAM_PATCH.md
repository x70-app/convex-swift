# Auth callback lifetime patch

Base: upstream Convex Swift commit `b82145572a70ac92b74353ff89a8d28dedcc9a84` (0.8.1 plus "Serialize operations on the AuthTokenProviderBridge", #28). This patch replaces our earlier `5c0e199ebab74214ef6910fc995367ac6fafad91`, which was based on `125b71b2f8725931a5b0e8252f0799ef2adad120`.

The installed Rust auth provider retains `AuthTokenProviderBridge`, whose refresh closure retains the token handler. Upstream #28 captures the new `AuthSession` weakly in that handler but still captures the FFI client strongly, which creates a path back to the client that owns the Tokio runtime. A client discarded without logout is then never freed, and a client discarded after logout can have its runtime released by a Rust worker, which panics.

This patch captures the class-bound FFI client weakly in the token handler. A token push that arrives while the client lives is queued as before, and the queued operation holds the client until it finishes on a Swift task. Pushes after client destruction are ignored. The patch does not change authentication decisions, operation order, token refresh behavior while the client lives, generated UniFFI code or the Rust binary.

`testDiscardedClientIsFreedWhileItsAuthBridgeIsRetained` and `testLoggedOutClientIsFreedWhileItsAuthBridgeIsRetained` use the real Swift auth client and bridge with an injected FFI fake. They retain the installed provider and the token handler, release both external client references, and wait for the FFI fake's deinit. Both time out against the strong capture; execution results are recorded in the pull request.

Upstream still has the strong capture in 0.9.0. The same change is proposed there in [#35](https://github.com/get-convex/convex-swift/pull/35); drop this patch once an adopted upstream release contains it. The upstream Apache-2.0 `LICENSE` is unchanged.

## Running the tests safely

`IntegrationTests.swift` clears and writes data on upstream's shared Convex deployment. A plain `swift test`, and also `swift test --filter ConvexMobileTests`, run it, because the test module has the same name. Run only the local tests:

```sh
swift test --disable-swift-testing --filter '^ConvexMobileTests\.(ConvexMobileTests|NumericDecodingTests)/'
```
