`ifndef CFS_MD_ITEM_MON_SV
  `define CFS_MD_ITEM_MON_SV

  class cfs_md_item_mon extends cfs_md_item_base;

      //Number of clock cycles from the previous item
      int unsigned prev_item_delay;

      //Lenght, in clock cycles, of the MD transfer
      int unsigned length;

      //Data monitored by the agent
      bit[7:0] data[$];

      //Offset of the data
      int unsigned offset;

      //Response
      cfs_md_response response;

      `uvm_object_utils(cfs_md_item_mon)

      function new(string name = "");
        super.new(name);
      endfunction

      //In UVM 1.1d the library version of this function returns 1 only if transaction
      //recording is enabled, so decide based on the begin and end times instead.
      function bit is_active();
        return (get_begin_time() != -1) && (get_end_time() == -1);
      endfunction

      //Get the data as a string, e.g. {'h15, 'h7c}
      virtual function string get_data_as_string();
        string data_as_string = "{";

        foreach(data[idx]) begin
          data_as_string = $sformatf("%0s'h%02x%0s", data_as_string, data[idx], idx == data.size() - 1 ? "" : ", ");
        end

        data_as_string = $sformatf("%0s}", data_as_string);

        return data_as_string;
      endfunction

      //Short text shown in the box of the transaction in the waveform
      virtual function string get_tr_label();
        string data_as_string = "{";

        foreach(data[idx]) begin
          data_as_string = $sformatf("%0s%02x%0s", data_as_string, data[idx], idx == data.size() - 1 ? "" : ",");
        end

        return $sformatf("offset:%0d data:%0s} resp:%0s", offset, data_as_string, response == CFS_MD_OKAY ? "OKAY" : "ERR");
      endfunction

      //Function to record the item as a UVM transaction (shown in the waveform)
      virtual function void do_record(uvm_recorder recorder);
        super.do_record(recorder);

        recorder.record_field("offset",          offset,          32, UVM_DEC);
        recorder.record_string("data",           get_data_as_string());
        recorder.record_string("resp",           response.name());
        recorder.record_field("length",          length,          32, UVM_DEC);
        recorder.record_field("prev_item_delay", prev_item_delay, 32, UVM_DEC);
      endfunction

      virtual function string convert2string();
        string data_as_string = get_data_as_string();

        return $sformatf("[%0t..%0s] data: %0s, size: %0d, offset: %0d, response: %0s, length: %0d, prev_item_delay: %0d", 
                         get_begin_time(), 
                         is_active() ? "" : $sformatf("%0t",  get_end_time()), 
                         data_as_string, data.size(), offset, response.name(), length, prev_item_delay);
      endfunction

    endclass

`endif