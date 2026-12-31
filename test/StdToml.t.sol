// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity >=0.8.13 <0.10.0;

import {Test, stdToml} from "../src/Test.sol";

contract StdTomlTest is Test {
    using stdToml for string;

    string root;
    string path;

    function setUp() public {
        root = vm.projectRoot();
        path = string.concat(root, "/test/fixtures/test.toml");
    }

    struct SimpleToml {
        uint256 a;
        string b;
    }

    struct NestedToml {
        uint256 a;
        string b;
        SimpleToml c;
    }

    function test_readToml() public view {
        string memory json = vm.readFile(path);
        assertEq(json.readUint(".a"), 123);
    }

    function test_writeToml() public {
        string memory json = "json";
        json.serialize("a", uint256(123));
        string memory semiFinal = json.serialize("b", string("test"));
        string memory finalJson = json.serialize("c", semiFinal);
        finalJson.write(path);

        string memory toml = vm.readFile(path);
        bytes memory data = toml.parseRaw("$");
        NestedToml memory decodedData = abi.decode(data, (NestedToml));

        assertEq(decodedData.a, 123);
        assertEq(decodedData.b, "test");
        assertEq(decodedData.c.a, 123);
        assertEq(decodedData.c.b, "test");
    }

    /*//////////////////////////////////////////////////////////////////////////
                                    keyExists
    //////////////////////////////////////////////////////////////////////////*/

    function test_KeyExists() public view {
        string memory toml = "a = 123\n\n[b]\nc = true";
        assertTrue(toml.keyExists("$"));
        assertTrue(toml.keyExists(".a"));
        assertTrue(toml.keyExists(".b"));
        assertTrue(toml.keyExists(".b.c"));
        assertFalse(toml.keyExists(".missing"));
        assertFalse(toml.keyExists(".b.missing"));
    }

    /*//////////////////////////////////////////////////////////////////////////
                                      readers
    //////////////////////////////////////////////////////////////////////////*/

    function test_ReadUint() public pure {
        string memory toml = "a = 123\n\n[b]\nc = 456";
        assertEq(toml.readUint(".a"), 123);
        assertEq(toml.readUint(".b.c"), 456);
    }

    function test_ReadUintArray() public pure {
        string memory toml = "a = [1, 2, 3]";
        uint256[] memory expected = new uint256[](3);
        expected[0] = 1;
        expected[1] = 2;
        expected[2] = 3;
        assertEq(toml.readUintArray(".a"), expected);
    }

    function test_ReadInt() public pure {
        string memory toml = "a = -123\n\n[b]\nc = 456";
        assertEq(toml.readInt(".a"), -123);
        assertEq(toml.readInt(".b.c"), 456);
    }

    function test_ReadIntArray() public pure {
        string memory toml = "a = [-1, 0, 2]";
        int256[] memory expected = new int256[](3);
        expected[0] = -1;
        expected[1] = 0;
        expected[2] = 2;
        assertEq(toml.readIntArray(".a"), expected);
    }

    function test_ReadBytes32() public pure {
        bytes32 expected = bytes32(uint256(1));
        string memory toml = string.concat('a = "', vm.toString(expected), '"');
        assertEq(toml.readBytes32(".a"), expected);
    }

    function test_ReadBytes32Array() public pure {
        bytes32[] memory expected = new bytes32[](2);
        expected[0] = bytes32(uint256(1));
        expected[1] = bytes32(uint256(2));
        string memory toml = string.concat('a = ["', vm.toString(expected[0]), '", "', vm.toString(expected[1]), '"]');
        assertEq(toml.readBytes32Array(".a"), expected);
    }

    function test_ReadString() public pure {
        string memory toml = 'a = "test"\n\n[b]\nc = "nested"';
        assertEq(toml.readString(".a"), "test");
        assertEq(toml.readString(".b.c"), "nested");
    }

    function test_ReadStringArray() public pure {
        string memory toml = 'a = ["foo", "bar"]';
        string[] memory expected = new string[](2);
        expected[0] = "foo";
        expected[1] = "bar";
        assertEq(toml.readStringArray(".a"), expected);
    }

    function test_ReadAddress() public pure {
        string memory toml = 'a = "0x1111111111111111111111111111111111111111"';
        assertEq(toml.readAddress(".a"), address(0x1111111111111111111111111111111111111111));
    }

    function test_ReadAddressArray() public pure {
        string memory toml =
            'a = ["0x1111111111111111111111111111111111111111", "0x2222222222222222222222222222222222222222"]';
        address[] memory expected = new address[](2);
        expected[0] = address(0x1111111111111111111111111111111111111111);
        expected[1] = address(0x2222222222222222222222222222222222222222);
        assertEq(toml.readAddressArray(".a"), expected);
    }

    function test_ReadBool() public pure {
        string memory toml = "a = true\nb = false";
        assertTrue(toml.readBool(".a"));
        assertFalse(toml.readBool(".b"));
    }

    function test_ReadBoolArray() public pure {
        string memory toml = "a = [true, false, true]";
        bool[] memory expected = new bool[](3);
        expected[0] = true;
        expected[1] = false;
        expected[2] = true;
        assertEq(toml.readBoolArray(".a"), expected);
    }

    function test_ReadBytes() public pure {
        string memory toml = 'a = "0x1234"';
        assertEq(toml.readBytes(".a"), hex"1234");
    }

    function test_ReadBytesArray() public pure {
        string memory toml = 'a = ["0x1234", "0xdeadbeef"]';
        bytes[] memory expected = new bytes[](2);
        expected[0] = hex"1234";
        expected[1] = hex"deadbeef";
        assertEq(toml.readBytesArray(".a"), expected);
    }

    /*//////////////////////////////////////////////////////////////////////////
                        readers with a default value (`...Or`)
    //////////////////////////////////////////////////////////////////////////*/

    function test_ReadUintOr() public view {
        string memory toml = "a = 123";
        assertEq(toml.readUintOr(".a", 7), 123);
        assertEq(toml.readUintOr(".missing", 7), 7);
    }

    function test_ReadUintArrayOr() public view {
        string memory toml = "a = [1, 2]";
        uint256[] memory expected = new uint256[](2);
        expected[0] = 1;
        expected[1] = 2;
        uint256[] memory defaultValue = new uint256[](1);
        defaultValue[0] = 7;

        assertEq(toml.readUintArrayOr(".a", defaultValue), expected);
        assertEq(toml.readUintArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadIntOr() public view {
        string memory toml = "a = -123";
        assertEq(toml.readIntOr(".a", -7), -123);
        assertEq(toml.readIntOr(".missing", -7), -7);
    }

    function test_ReadIntArrayOr() public view {
        string memory toml = "a = [-1, 2]";
        int256[] memory expected = new int256[](2);
        expected[0] = -1;
        expected[1] = 2;
        int256[] memory defaultValue = new int256[](1);
        defaultValue[0] = -7;

        assertEq(toml.readIntArrayOr(".a", defaultValue), expected);
        assertEq(toml.readIntArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadBytes32Or() public view {
        bytes32 expected = bytes32(uint256(1));
        bytes32 defaultValue = bytes32(uint256(7));
        string memory toml = string.concat('a = "', vm.toString(expected), '"');

        assertEq(toml.readBytes32Or(".a", defaultValue), expected);
        assertEq(toml.readBytes32Or(".missing", defaultValue), defaultValue);
    }

    function test_ReadBytes32ArrayOr() public view {
        bytes32[] memory expected = new bytes32[](2);
        expected[0] = bytes32(uint256(1));
        expected[1] = bytes32(uint256(2));
        bytes32[] memory defaultValue = new bytes32[](1);
        defaultValue[0] = bytes32(uint256(7));
        string memory toml = string.concat('a = ["', vm.toString(expected[0]), '", "', vm.toString(expected[1]), '"]');

        assertEq(toml.readBytes32ArrayOr(".a", defaultValue), expected);
        assertEq(toml.readBytes32ArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadStringOr() public view {
        string memory toml = 'a = "test"';
        assertEq(toml.readStringOr(".a", "default"), "test");
        assertEq(toml.readStringOr(".missing", "default"), "default");
    }

    function test_ReadStringArrayOr() public view {
        string memory toml = 'a = ["foo", "bar"]';
        string[] memory expected = new string[](2);
        expected[0] = "foo";
        expected[1] = "bar";
        string[] memory defaultValue = new string[](1);
        defaultValue[0] = "default";

        assertEq(toml.readStringArrayOr(".a", defaultValue), expected);
        assertEq(toml.readStringArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadAddressOr() public view {
        address expected = address(0x1111111111111111111111111111111111111111);
        address defaultValue = address(0x2222222222222222222222222222222222222222);
        string memory toml = 'a = "0x1111111111111111111111111111111111111111"';

        assertEq(toml.readAddressOr(".a", defaultValue), expected);
        assertEq(toml.readAddressOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadAddressArrayOr() public view {
        string memory toml =
            'a = ["0x1111111111111111111111111111111111111111", "0x2222222222222222222222222222222222222222"]';
        address[] memory expected = new address[](2);
        expected[0] = address(0x1111111111111111111111111111111111111111);
        expected[1] = address(0x2222222222222222222222222222222222222222);
        address[] memory defaultValue = new address[](1);
        defaultValue[0] = address(0x3333333333333333333333333333333333333333);

        assertEq(toml.readAddressArrayOr(".a", defaultValue), expected);
        assertEq(toml.readAddressArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadBoolOr() public view {
        string memory toml = "a = false";
        assertFalse(toml.readBoolOr(".a", true));
        assertTrue(toml.readBoolOr(".missing", true));
    }

    function test_ReadBoolArrayOr() public view {
        string memory toml = "a = [true, false]";
        bool[] memory expected = new bool[](2);
        expected[0] = true;
        expected[1] = false;
        bool[] memory defaultValue = new bool[](1);
        defaultValue[0] = true;

        assertEq(toml.readBoolArrayOr(".a", defaultValue), expected);
        assertEq(toml.readBoolArrayOr(".missing", defaultValue), defaultValue);
    }

    function test_ReadBytesOr() public view {
        string memory toml = 'a = "0x1234"';
        assertEq(toml.readBytesOr(".a", hex"abcd"), hex"1234");
        assertEq(toml.readBytesOr(".missing", hex"abcd"), hex"abcd");
    }

    function test_ReadBytesArrayOr() public view {
        string memory toml = 'a = ["0x1234", "0xdeadbeef"]';
        bytes[] memory expected = new bytes[](2);
        expected[0] = hex"1234";
        expected[1] = hex"deadbeef";
        bytes[] memory defaultValue = new bytes[](1);
        defaultValue[0] = hex"abcd";

        assertEq(toml.readBytesArrayOr(".a", defaultValue), expected);
        assertEq(toml.readBytesArrayOr(".missing", defaultValue), defaultValue);
    }

    /*//////////////////////////////////////////////////////////////////////////
                                    serialize
    //////////////////////////////////////////////////////////////////////////*/

    // `serialize` accumulates JSON in memory and only converts it to TOML on `write`, so each test
    // writes the serialized object to a file and reads it back with the matching reader. Every
    // test uses its own object key, which also names its file: tests run in parallel, so they must
    // not share a file. `cache/` is git-ignored, so the tracked fixtures are left untouched.

    function _writeAndRead(string memory name, string memory serialized) internal returns (string memory) {
        string memory file = string.concat(root, "/cache/", name, ".toml");
        serialized.write(file);
        string memory toml = vm.readFile(file);
        vm.removeFile(file);
        return toml;
    }

    function test_SerializeRootObject() public {
        string memory toml = "serializeRootObject";
        string memory result = toml.serialize('{"a":123,"b":"test"}');
        string memory written = _writeAndRead(toml, result);
        assertEq(written.readUint(".a"), 123);
        assertEq(written.readString(".b"), "test");
    }

    function test_SerializeBool() public {
        string memory toml = "serializeBool";
        string memory written = _writeAndRead(toml, toml.serialize("a", true));
        assertTrue(written.readBool(".a"));
    }

    function test_SerializeBoolArray() public {
        string memory toml = "serializeBoolArray";
        bool[] memory values = new bool[](2);
        values[0] = true;
        values[1] = false;
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readBoolArray(".a"), values);
    }

    function test_SerializeUintArray() public {
        string memory toml = "serializeUintArray";
        uint256[] memory values = new uint256[](2);
        values[0] = 1;
        values[1] = 2;
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readUintArray(".a"), values);
    }

    function test_SerializeInt() public {
        string memory toml = "serializeInt";
        string memory written = _writeAndRead(toml, toml.serialize("a", int256(-123)));
        assertEq(written.readInt(".a"), -123);
    }

    function test_SerializeIntArray() public {
        string memory toml = "serializeIntArray";
        int256[] memory values = new int256[](2);
        values[0] = -1;
        values[1] = 2;
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readIntArray(".a"), values);
    }

    function test_SerializeAddress() public {
        string memory toml = "serializeAddress";
        address value = address(0x1111111111111111111111111111111111111111);
        string memory written = _writeAndRead(toml, toml.serialize("a", value));
        assertEq(written.readAddress(".a"), value);
    }

    function test_SerializeAddressArray() public {
        string memory toml = "serializeAddressArray";
        address[] memory values = new address[](2);
        values[0] = address(0x1111111111111111111111111111111111111111);
        values[1] = address(0x2222222222222222222222222222222222222222);
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readAddressArray(".a"), values);
    }

    function test_SerializeBytes32() public {
        string memory toml = "serializeBytes32";
        bytes32 value = bytes32(uint256(1));
        string memory written = _writeAndRead(toml, toml.serialize("a", value));
        assertEq(written.readBytes32(".a"), value);
    }

    function test_SerializeBytes32Array() public {
        string memory toml = "serializeBytes32Array";
        bytes32[] memory values = new bytes32[](2);
        values[0] = bytes32(uint256(1));
        values[1] = bytes32(uint256(2));
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readBytes32Array(".a"), values);
    }

    function test_SerializeBytes() public {
        string memory toml = "serializeBytes";
        bytes memory value = hex"1234";
        string memory written = _writeAndRead(toml, toml.serialize("a", value));
        assertEq(written.readBytes(".a"), value);
    }

    function test_SerializeBytesArray() public {
        string memory toml = "serializeBytesArray";
        bytes[] memory values = new bytes[](2);
        values[0] = hex"1234";
        values[1] = hex"deadbeef";
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readBytesArray(".a"), values);
    }

    function test_SerializeStringArray() public {
        string memory toml = "serializeStringArray";
        string[] memory values = new string[](2);
        values[0] = "foo";
        values[1] = "bar";
        string memory written = _writeAndRead(toml, toml.serialize("a", values));
        assertEq(written.readStringArray(".a"), values);
    }

    function test_SerializeAccumulatesKeys() public {
        string memory toml = "serializeAccumulatesKeys";
        toml.serialize("a", uint256(1));
        string memory written = _writeAndRead(toml, toml.serialize("b", true));
        assertEq(written.readUint(".a"), 1);
        assertTrue(written.readBool(".b"));
    }

    /*//////////////////////////////////////////////////////////////////////////
                                      write
    //////////////////////////////////////////////////////////////////////////*/

    // With a `valueKey` the serialized object replaces only the value at that key of an existing
    // file, instead of overwriting the whole file.
    function test_WriteTomlValueKey() public {
        string memory file = string.concat(root, "/cache/std-toml-write-value-key.toml");
        vm.writeFile(file, "a = 1\nb = 2");

        string memory toml = "writeTomlValueKey";
        string memory serialized = toml.serialize("x", uint256(10));
        serialized.write(file, "b");

        string memory written = vm.readFile(file);
        assertEq(written.readUint(".a"), 1);
        assertEq(written.readUint(".b.x"), 10);

        vm.removeFile(file);
    }
}
