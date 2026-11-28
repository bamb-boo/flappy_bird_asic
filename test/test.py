# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # Set the clock period to ~40 ns (25 MHz VGA pixel clock)
    clock = Clock(dut.clk, 40, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1

    dut._log.info("Testing VGA hsync and bidirectional pins")

    # Verify all uio pins are configured as inputs (0)
    assert int(dut.uio_oe.value) == 0

    # Sample hsync (bit 7 of uo_out) over 1 full horizontal line (800 pixels)
    hsync_values = set()
    for _ in range(800):
        await ClockCycles(dut.clk, 1)
        hsync_bit = (int(dut.uo_out.value) >> 7) & 1
        hsync_values.add(hsync_bit)

    # hsync must toggle between 0 and 1 during an 800-clock VGA scanline
    assert hsync_values == {0, 1}, f"Expected hsync to toggle, saw {hsync_values}"

    # Simulate pressing the flap button (ui_in[0] = 1)
    dut.ui_in.value = 1
    await ClockCycles(dut.clk, 10)
